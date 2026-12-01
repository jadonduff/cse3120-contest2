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
WindowName  BYTE "ASM Windows App",0
className   BYTE "ASMWin",0
MainWin WNDCLASS <NULL,WinProc,NULL,NULL,NULL,NULL,NULL,COLOR_WINDOW,NULL,className>
msg	      MSGStruct <>
hMainWnd  DWORD ?
hInstance DWORD ?
GreetTitle BYTE "Main Window Active",0
GreetText  BYTE "This is a test",0

; Code is using WinMain instead of Main
; We are improving Connect 4, including using a window instead
.code
WinMain PROC

; Get a handle to the current process.
	INVOKE GetModuleHandle, NULL
	mov hInstance, eax
	mov MainWin.hInstance, eax

; Load the program's icon and cursor.
	INVOKE LoadIcon, NULL, IDI_APPLICATION
	mov MainWin.hIcon, eax
	INVOKE LoadCursor, NULL, IDC_ARROW
	mov MainWin.hCursor, eax

; Register the window class.
	INVOKE RegisterClass, ADDR MainWin



Exit_Program:
	  INVOKE ExitProcess,0
WinMain ENDP

WinProc PROC,
	hWnd:DWORD, localMsg:DWORD, wParam:DWORD, lParam:DWORD

    INVOKE DefWindowProc, hWnd, localMsg, wParam, lParam
    ret

WinProc ENDP
END WinMain
