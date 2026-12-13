"""Download MNIST into work/data/MNIST/raw with torchvision's md5-checked downloader (TLS verification ON).
Written for the L2 audit so the authors' scripts take their no-download branch (they disable TLS checks)."""
import sys
from torchvision.datasets import MNIST
root = sys.argv[1]
MNIST(root=root, train=True, download=True)
MNIST(root=root, train=False, download=True)
print("ok", root)
