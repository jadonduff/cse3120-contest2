; CSE3120 Contest 2 - Connect 4 
; Authors: Jadon Duff and Ryan Gomes

.386
.model flat,STDCALL

; Libraries
INCLUDE Irvine32.inc
INCLUDE GraphWin.inc

INCLUDELIB gdi32.lib
INCLUDELIB user32.lib

.data

msg	      MSGStruct <>
hMainWnd  DWORD ?
hInstance DWORD ?

; Code is using WinMain instead of Main
; We are improving Connect 4, including using a window instead
.code
WinMain PROC

WinMain ENDP

WinProc PROC,
	hWnd:DWORD, localMsg:DWORD, wParam:DWORD, lParam:DWORD

WinProc ENDP
END WinMain
