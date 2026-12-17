@echo off
setlocal
title DeepSeek - Chenfeng
set "PY=%LOCALAPPDATA%\Programs\Python\Python312\python.exe"
if not exist "%PY%" goto missing
"%PY%" -I "%~dp0Start-DeepSeek.py" %*
if errorlevel 1 goto failed
exit /b 0
:missing
echo Python 3.12 was not found. Please check your Python installation.
exit /b 1
:failed
echo Launch failed. Please copy only the error text, never your API key.
pause
exit /b 1
