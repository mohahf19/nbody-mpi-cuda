import numpy as np

class Simulation():


    def __init__(self, n, n_iter) -> None:
        self.n_start = 0
        self.n = n
        self.n_loc = self.n
        self.n_iter = n_iter
        self.h_n = self.h_m = 1/self.n
        self.f = lambda x, y: - 200 * np.sin(10*np.pi*x) * np.sin(10*np.pi*y)
        self.x, self.y = np.meshgrid(np.linspace(0, 1, self.n), np.linspace(0, 1, self.n))
        self.x, self.y = self.x[self.n_start:self.n_start+self.n_loc, :], self.y[self.n_start:self.n_start+self.n_loc, :]
        self.u, self.u0 = np.zeros((self.n_loc, self.n)), np.zeros((self.n_loc, self.n))

    def set_initial_conditions(self):
        self.f_ = self.f(self.x, self.y)

    def compute(self):
        s = 0
        while (s < self.n_iter):
            l2 = self.compute_step()
            self.u, self.u0 = self.u0, self.u
            s += 1

        return l2, s
    
    def compute_step(self):

        self.u[1:self.n_loc-1, 1:-1] = 0.25 * (
            self.u0[:self.n_loc-2, 1:-1] + self.u0[2:, 1:-1] + self.u0[1:self.n_loc-1, 0:-2]
          + self.u0[1:self.n_loc-1, 2:] - self.f_[1:self.n_loc-1, 1:-1] * self.h_m * self.h_n)

        l2 = np.linalg.norm(self.u[1:self.n_loc-1, 1:-1]-self.u0[1:self.n_loc-1, 1:-1]) ** 2

        return l2