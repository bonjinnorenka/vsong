# cx_Oracle compatibility shim: `import cx_Oracle` resolves to python-oracledb.
# cx_Oracle is deprecated and has no aarch64/py3.12 wheel; python-oracledb
# exposes the same API (init_oracle_client/connect/cursor).
#
# oracledb.connect() takes at most one positional arg, whereas legacy
# cx_Oracle.connect() accepted (user, password, dsn) positionally.
# The wrapper below maps the legacy positional form to oracledb kwargs.
import sys
import oracledb

_orig_connect = oracledb.connect


def _connect(*args, **kwargs):
    keys = ("user", "password", "dsn")
    for key, value in zip(keys, args):
        kwargs.setdefault(key, value)
    return _orig_connect(**kwargs)


oracledb.connect = _connect
sys.modules[__name__] = oracledb
