#!/bin/sh
set -eu
cd "$(dirname "$0")"
exec php -d display_errors=0 -S 127.0.0.1:17840 -t public index.php
