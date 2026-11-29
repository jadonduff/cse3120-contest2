; CSE3120 Contest 2 - Connect 4 
; Authors: Jadon Duff and Ryan Gomes

INCLUDE Irvine32.inc
INCLUDE GraphWin.inc

.data
ClassName BYTE "Connect4Class",0
AppName BYTE "Connect 4",0

wc WNDCLASS <NULL, WinProc, NULL, NULL, NULL, NULL, NULL, \
    COLOR_WINDOW, NULL, ClassName>

msg MSGStruct <>
hInstance DWORD ?

.code
WinMain PROC



WinMain ENDP

WinProc PROC,
	hWnd:DWORD, localMsg:DWORD, wParam:DWORD, lParam:DWORD

WinProc ENDP

END WinMain