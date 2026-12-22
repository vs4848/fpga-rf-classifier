SCALE = 32768          # 2^15
MAX_INT = 32767         # largest value a 16-bit signed integer can hold
MIN_INT = -SCALE         # most negative value a 16-bit signed integer can hold

def to_fixed(value):
    n = round(value*SCALE)                      # scale it and round it
    if n > MAX_INT:
        n = MAX_INT
    if n < MIN_INT:
        n = MIN_INT
    return n

def from_fixed(n):
    return n/SCALE

def fixed_mul(a, b):
    # a and b are Q1.15 integers; return a Q1.15 integer
    return (a*b) >> 15

if __name__ == "__main__":
    for v in [0.719, -0.25, 1.0, -1.0, 1.7]:
        n = to_fixed(v)
        print(v, n, from_fixed(n))

    a = to_fixed(0.5)
    b = to_fixed(-0.25)
    p = fixed_mul(a, b)
    print("mul:", p, from_fixed(p))