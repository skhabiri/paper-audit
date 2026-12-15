"""Stage the sha256-checked CIFAR-100 tarball where TFDS 4.9.9 finds it without downloading, then prepare and print sizes.

usage: python tfds_stage.py <cifar-100-binary.tar.gz> <TFDS data dir>
TFDS looks for <data dir>/downloads/<get_dl_fname(url, sha256)> plus a .INFO file next to it
(tensorflow_datasets/core/download/download_manager.py:372-388, resource.py:167-201).
"""
import hashlib, shutil, sys
from etils import epath
import tensorflow_datasets as tfds
from tensorflow_datasets.core.download import checksums as C, resource as R

URL = "https://www.cs.toronto.edu/~kriz/cifar-100-binary.tar.gz"
SHA = "58a81ae192c23a4be8b1804d68e518ed807d710a4eb253b1f2a199162a40d8ec"
SIZE = 168513733  # tensorflow_datasets/url_checksums/cifar100.txt
src, data_dir = sys.argv[1], sys.argv[2]
got = hashlib.sha256(open(src, "rb").read()).hexdigest()
print("tarball sha256", got, "OK" if got == SHA else "MISMATCH")
assert got == SHA
dl = epath.Path(data_dir) / "downloads"; dl.mkdir(parents=True, exist_ok=True)
dst = dl / R.get_dl_fname(URL, SHA)
if not R.is_locally_cached(dst):
    shutil.copyfile(src, dst)
    R.write_info_file(url=URL, path=dst, dataset_name="cifar100", original_fname="cifar-100-binary.tar.gz",
                      url_info=C.UrlInfo(size=SIZE, checksum=SHA, filename="cifar-100-binary.tar.gz"))
print("staged", dst)
b = tfds.builder("cifar100", data_dir=data_dir)
b.download_and_prepare()
print("version", b.info.version)
for s in ("train", "test", "train[:45000]", "train[45000:]"):
    print("SPLIT", s, int(tfds.load("cifar100", split=s, data_dir=data_dir).cardinality()))
