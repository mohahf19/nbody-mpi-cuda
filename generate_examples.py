import argparse
from pathlib import Path
import random
import math
from scipy.special import lambertw

parser = argparse.ArgumentParser(
    description="Generate examples for the n-body problem."
)

parser.add_argument(
    "--strong-min-n",
    type=int,
    default=2**10,
    help="Minimum number of bodies for strong scaling.",
)

parser.add_argument(
    "--strong-max-n",
    type=int,
    default=2**20,
    help="Maximum number of bodies for strong scaling.",
)


parser.add_argument(
    "--weak-n", type=int, default=2**15, help="Number of bodies for weak scaling."
)

parser.add_argument(
    "--weak-min-p",
    type=int,
    default=1,
    help="Minimum number of processes for weak scaling.",
)

parser.add_argument(
    "--weak-max-p",
    type=int,
    default=2**8,
    help="Maximum number of processes for weak scaling.",
)


args = parser.parse_args()

DIM_SCALE = 100
SPEED_SCALE = 10
MASS_SCALE = 100


def get_random_value(
    scale: float, shift: float = 0.5, internal_scale: float = 2.0
) -> float:
    return (random.random() - shift) * scale * internal_scale


class Particle:
    def __init__(
        self,
        x: float,
        y: float,
        z: float,
        vx: float,
        vy: float,
        vz: float,
        m: float,
        ID: int,
        V: float,
    ):
        self.x = x
        self.y = y
        self.z = z
        self.vx = vx
        self.vy = vy
        self.vz = vz
        self.m = m
        self.ID = ID
        self.V = V

    @classmethod
    def generate_particle(cls, ID: int) -> "Particle":
        x = round(get_random_value(DIM_SCALE), 3)
        y = round(get_random_value(DIM_SCALE), 3)
        z = round(get_random_value(DIM_SCALE), 3)

        vx = round(get_random_value(SPEED_SCALE), 3)
        vy = round(get_random_value(SPEED_SCALE), 3)
        vz = round(get_random_value(SPEED_SCALE), 3)

        m = round(get_random_value(MASS_SCALE, internal_scale=1, shift=0), 3)
        V = 1
        return cls(x, y, z, vx, vy, vz, m, ID, V)


def generate_and_write_example(n: int, filepath: Path) -> None:
    print("Writing to file", filepath)
    with open(filepath, "w") as f:
        f.write(f"{n}\n")
        for ind in range(1, n + 1):
            particle = Particle.generate_particle(ind)
            f.write(
                f"{particle.x}\t{particle.y}\t{particle.z}\t"
                f"{particle.vx}\t{particle.vy}\t{particle.vz} "
                f"{particle.m}\t{particle.ID}\t{particle.V}\n"
            )


# Strong scaling
generated_examples = Path(__file__).parent / "examples" / "generated"
generated_examples.mkdir(parents=True, exist_ok=True)
weak_examples = generated_examples / "weak"
weak_examples.mkdir(parents=True, exist_ok=True)
strong_examples = generated_examples / "strong"
strong_examples.mkdir(parents=True, exist_ok=True)

# # Strong scaling
# for power in range(
#     int(math.log2(args.strong_min_n)), int(math.log2(args.strong_max_n)) + 1
# ):
#     n_particles = 2**power
#     generate_and_write_example(n_particles, strong_examples / f"{n_particles}.txt")


# Weak scaling
print(
    f"Work with 1 process: {args.weak_n * math.log(args.weak_n):.3f}",
)
for power in range(
    int(math.log2(args.weak_min_p)), int(math.log2(args.weak_max_p)) + 1
):
    num_processes = 2**power
    n_particles_p = int(
        math.exp(
            lambertw(args.weak_n * math.log(args.weak_n) * num_processes).real
        )
    )
    print(
        f"Work with {num_processes} processes per process: {n_particles_p * math.log(n_particles_p) / num_processes:.3f} using {n_particles_p} particles"
    )
    generate_and_write_example(
        n_particles_p, weak_examples / f"{n_particles_p}_{num_processes}.txt"
    )
