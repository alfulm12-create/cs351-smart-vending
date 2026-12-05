@echo off
REM Installs the Python packages (first time) and starts the interface
cd /d "%~dp0"
set PY=python
where py >nul 2>nul && set PY=py
%PY% -m pip install -q -r requirements.txt
start "" http://127.0.0.1:5000
%PY% app.py
pause
