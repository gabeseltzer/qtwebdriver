import os
import subprocess as sp
import sys

# Optional first argument: output file (used by the CMake build).
# Defaults to the in-tree location used by the gyp build.
filename = sys.argv[1] if len(sys.argv) > 1 else "./src/webdriver/webdriver_version.cc"
p = sp.Popen(["git", "describe" , "--abbrev=10", "--dirty", "--always"], stdin=sp.PIPE, stdout=sp.PIPE,
             cwd=os.path.dirname(os.path.abspath(__file__)))

data = p.stdout.readline()

content = ("namespace webdriver {\n"
           "extern const char kProductName[] = \"WebDriver-cisco-cmt\";\n"
           "extern const char kVersionNumber[] = \"1.3.3\";\n"
           "extern const char kBuildTime[] = __TIME__;\n"
           "extern const char kBuildDate[] = __DATE__;\n"
           "extern const char kLastChanges[] = \"" + data.strip().decode("utf-8") + "\";\n"
           "}")

p.stdout.close()
p.stdin.close()
p.wait()

# Only touch the file when the content changes to avoid needless rebuilds.
old_content = None
if os.path.exists(filename):
    with open(filename, "r") as f:
        old_content = f.read()

if old_content != content:
    out_dir = os.path.dirname(filename)
    if out_dir:
        os.makedirs(out_dir, exist_ok=True)
    with open(filename, "w") as versionfile:
        versionfile.write(content)
