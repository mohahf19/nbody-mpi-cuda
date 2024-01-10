import argparse
import time
from simulation import Simulation

# Setup arguments
parser = argparse.ArgumentParser()
parser.add_argument('-m', type=int, default=512)
parser.add_argument('-n', type=int, default=512)
parser.add_argument('-n_iter', type=int, default=50)
args = parser.parse_args()


if __name__ == "__main__":
    start_time = time.time()
    simu = Simulation(args.n, args.n_iter)
    simu.set_initial_conditions()
    l2, s = simu.compute()
    print(l2, s, time.time()-start_time)

