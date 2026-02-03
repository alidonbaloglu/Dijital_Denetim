@echo off
echo Windows uygulamasi baslatiliyor...
echo Lutfen bekleyin, loglar log.txt dosyasina yaziliyor...
C:\Users\ali.donbaloglu\flutter\bin\flutter run -d windows -v > log.txt 2>&1
echo.
echo Islem bitti. Log dosyasinin son satirlari:
echo ----------------------------------------
tail -n 20 log.txt 2>nul || type log.txt
echo ----------------------------------------
echo.
pause
