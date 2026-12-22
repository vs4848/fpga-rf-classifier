import math
from model_fixedpoint import to_fixed, fixed_mul

STEPS = 14
# turn sizes as integers, where 32768 means 180 degrees
ANGLES = [round(math.degrees(math.atan(2**-k)) / 180 * 32768) for k in range(STEPS)]

def cordic_angle(i, q):
    angle = 0
    if i<0:                 # arrow points left
        i = -i
        q = -q
        angle = 32768         # 180 degrees, in our integer units
    for k in range(STEPS):
        if q > 0:                    # above the line: turn down
            new_i = i + (q >> k)
            new_q = q - (i >> k)
            angle = angle + ANGLES[k]
        else:                        # below the line: turn up
            new_i = i - (q >> k)
            new_q = q + (i >> k)
            angle = angle - ANGLES[k]
        i = new_i
        q = new_q
    return (angle + 32768) % 65536 - 32768     # keep it between -180 and 180

def cordic_rotate(i, q, angle):
    """Turn the arrow counterclockwise by angle, where 32768 means 180 degrees."""
    if angle > 16384:                # more than 90: flip first
        i = -i
        q = -q
        angle = angle - 32768
    elif angle < -16384:             # less than -90: flip first
        i = -i
        q = -q
        angle = angle + 32768
    for k in range(STEPS):
        if angle>0:                     # still need to turn up
            new_i = i - (q >> k)
            new_q = q + (i >> k)
            angle = angle - ANGLES[k]
        else:                        # went too far: turn down
            new_i = i + (q >> k)
            new_q = q - (i >> k)
            angle = angle + ANGLES[k]
        i = new_i
        q = new_q
    return fixed_mul(i, 19898), fixed_mul(q, 19898)

if __name__ == "__main__":
    for deg in [30, 60, -20, 80, 150, 225]:
        i = to_fixed(0.9 * math.cos(math.radians(deg)))
        q = to_fixed(0.9 * math.sin(math.radians(deg)))
        print(deg, round(cordic_angle(i, q) / 32768 * 180, 3))

    print(cordic_rotate(16384, 0, 8192))
    print(cordic_rotate(16384, 0, 16384))