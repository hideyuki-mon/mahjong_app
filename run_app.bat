@echo off
chcp 65001 >nul
echo ========================================
echo  麻雀点数計算アプリ 起動スクリプト
echo ========================================
echo.
echo 注意: プロジェクトが「デスクトップ」等の日本語フォルダにあると
echo       ビルドが失敗する場合があります。
echo.
echo その場合は、mahjong_app フォルダを
echo C:\projects\mahjong_app にコピーしてから
echo そのフォルダでこのファイルを実行してください。
echo.
echo ========================================
echo.

cd /d "%~dp0"
flutter run
pause
