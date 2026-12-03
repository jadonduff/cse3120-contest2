; CSE3120 Contest 2 - Connect 4 
; Authors: Jadon Duff and Ryan Gomes

.386
.model flat,STDCALL

; Libraries
INCLUDE Irvine32.inc
INCLUDE GraphWin.inc

INCLUDELIB gdi32.lib
INCLUDELIB user32.lib

PAINTSTRUCT STRUCT
hdc DWORD ?
fErase DWORD ?
rcPaint RECT <>
fRestore DWORD ?
fIncUpdate DWORD ?
rgbReserved BYTE 32 DUP(?)
PAINTSTRUCT ENDS

WM_PAINT = 000Fh
BeginPaint PROTO, hWnd:DWORD, lpPaint:PTR PAINTSTRUCT
EndPaint PROTO, hWnd:DWORD, lpPaint:PTR PAINTSTRUCT
Ellipse PROTO STDCALL, :DWORD, :SDWORD, :SDWORD, :SDWORD, :SDWORD
InvalidateRect PROTO STDCALL, :DWORD, :DWORD, :DWORD
MoveToEx PROTO STDCALL, :DWORD, :SDWORD, :SDWORD, :DWORD
LineTo PROTO STDCALL, :DWORD, :SDWORD, :SDWORD
CreatePen PROTO :DWORD, :SDWORD, :DWORD
SelectObject PROTO :DWORD, :DWORD
PS_SOLID EQU 0

.data
WindowName  BYTE "ASM Windows App",0
className   BYTE "ASMWin",0
MainWin WNDCLASS <NULL,WinProc,NULL,NULL,NULL,NULL,NULL,COLOR_WINDOW,NULL,className>
WS_OVERLAPPEDWINDOW EQU 00CF0000h
msg	      MSGStruct <>
hMainWnd  DWORD ?
hInstance DWORD ?
GreetTitle BYTE "Main Window Active",0
GreetText  BYTE "This is a test",0
ps PAINTSTRUCT <>
holder DWORD ?
holdX DWORD ?
holdY DWORD ?
hPen DWORD ?
curMove BYTE 0
playerTarget BYTE 9
needsRender BYTE 0
winner BYTE 0
captionWin BYTE "You Win",0
infoMsgWin BYTE "Congratulations, you have won!",0
captionLose BYTE "You Lose",0
infoMsgLose BYTE "You have lost to the AI.",0

row BYTE 6
cols Byte 7
board BYTE 42 DUP (' ')
tempBoard BYTE 42 DUP (' ') ;for modifying during minimax
columnSeparator BYTE " | ", 0
rowSeparator BYTE "  |   |   |   |   |   |"
prompt BYTE "Enter a number...", 0
awinsmsg BYTE "You Win!", 0
bwinsmsg BYTE "You Lose.", 0
drawmsg BYTE "Game ends in a draw...", 0

; Code is using WinMain instead of Main
; We are improving Connect 4, including using a window instead
.code

GetUserMove PROC USES edx
	mov		edx, OFFSET prompt
	call	WriteString
	call	ReadInt
	mov		ecx, eax
	ret

GetUserMove ENDP

;Currently, the AI just picks the best column looking only 1 move into the future. This will be replaced with minimax.
;Returns the column in ecx
GetAIMove PROC uses eax edx

	call SaveBoardToTemp ;save the board to tempBoard

	;Test each possible move in col 1-7 and score that board. Return the column that yields the highest scoring board.
	;set the baseline score to a large number (the AI wants to prioritize small/negative scores)
	mov eax, 9999
	;and push a dummy column on the stack
	push 0

	mov ecx, 7
	testMoves:
		call RestoreBoardFromTemp ;reset the board before testing a different move
		cmp board[34 + ecx], ' '
		jne loopTest ;if the column is full we can't check it

		;if the column is not full, we can test the move
		mov esi, ecx
		dec esi ;to account for zero-based column indexing
		mov edx, 'B'
		call TestMove

		;then score the resulting board (result in ebx)
		call ScoreBoard

		;The ai wants to get the lowest score because player B is "rewarded" with negative points
		;if the resulting score (in ebx) is less than the current score (in eax), we update the current score and record the column by pushing it to the stack
		cmp ebx, eax
		jg loopTest

		mov eax, ebx
		pop edx ;throw away the old column in an unused register
		push ecx ;push the current column (which gave a good score) onto the stack


	loopTest:
	loop testMoves
	pop ecx ;put the column into ecx and return
	dec ecx ;to convert to zero-based indexing
	call RestoreBoardFromTemp
	ret

GetAIMove ENDP


;Takes a column to move in esi. Assumes that the column number is between 0-6 and that the column is not full
;also takes a player piece (e.g 'A' or 'B' in edx)
TestMove PROC uses esi
	findEmpty:
	cmp board[esi], ' '
	je makeMove
	add esi, 7
	jmp findEmpty

	makeMove:
	mov board[esi], dl

	ret
TestMove ENDP

;Returns (in EBX) an int representing how favorable the score is for each player. Player A receives positive values as rewards while player B receives negative values
ScoreBoard PROC uses eax ecx esi

	xor eax, eax
	xor ebx, ebx ;set the current score to zero

	;check the center column
	;any piece in the center column counts for 2 points to encourage playing near the center
	mov ecx, 6
	mov esi, 3 ;start with row 0 col 3, then check row 1 col 3, etc
	CheckCenter:
		testA:
		cmp board[esi], 'A'
		jne testB
		add ebx, 2

		testB:
		cmp board[esi], 'B'
		jne endCenterLoop
		sub ebx, 2 ;if player B has a piece in the center we should subtract points

		endCenterLoop:
		add esi, 7
		loop CheckCenter

	mov ecx, 42 ;we want to check all cells in the board
	CheckBoard:
	;use the helper check functions to check groups of 4
	;any time player A has 2/4 and two empty spaces, we add 10 to the score
	;any time player A has 3/4 and an empty space, we add 75 to the score
	;any time player A has 4 in a row, we add 5000 to the score (since winning is always the best option)

	;----important caveat----
	;currently the ai is only ever looking one move ahead to see which move will give it the best score.
	;this means it does not correctly notice when player A is one move away from winning
	;to fix this, playerA having 3 in a row should be weighted heavier than the ai making 3 in a row to encourage the ai to block

	;any time player B meets one of the above conditions, we subtract that amount from the score
	mov esi, ecx
	dec esi ;to properly handle index zero
	;Each of the helper functions takes a value in esi which is the starting cell to check from
	;and returns a value in ax where al = # of Player A pieces and ah = # of Player B pieces.
	call CheckRight
	call adjustScore

	call CheckUp
	call adjustScore

	call CheckUpRight
	call adjustScore

	call CheckDownRight
	call adjustScore

	;ebx has been adjusted for all appropriate groups starting from cell esi
	loop CheckBoard

	;now return with the score in ebx
	ret

ScoreBoard ENDP

;takes param ax where al is the # of player A pieces in that group and ah is the # of player B pieces in that group
;adjusts the score (in ebx) by the respective amount
adjustScore PROC
	;if no player has pieces in this group, jump to the end
	cmp ax, 0
	je endCheckB

	check2A:
		cmp al, 2
		jne check3A

		;if player A has two pieces, check if the other two cells are empty
		cmp ah, 0
		jne check3A
		;if they are empty, we can add 10 to eax.
		add ebx, 10

	check3A:
		cmp al, 3
		jne check4A

		;if playerA has three pieces, check if the other cell is empty
		cmp ah, 0
		jne check4A
		;if it is empty, we add 2000 to eax
		add ebx, 1000

	check4A:
		cmp al, 4
		jne endCheckA

		;if player A controls 4/4 cells, they win and should recieve 5000 points
		add ebx, 5000

	endCheckA:
	;now check all the same conditions but for player B and instead of adding to eax, subtract from eax.
	check2B:
		cmp ah, 2
		jne check3B

		;if player B has two pieces, check if the other two cells are empty
		cmp al, 0
		jne check3B
		;if they are empty, we can sub 10 from eax.
		sub ebx, 10

	check3B:
		cmp ah, 3
		jne check4B

		;if player B has three pieces, check if the other two cells are empty
		cmp al, 0
		jne check4B
		;if they are empty, we can sub 75 from eax.
		sub ebx, 75
	check4B:
		cmp ah, 4
		jne endCheckB

		;if player B has 4 pieces, they win and should receive -5000 points
		sub ebx, 5000

	endCheckB:
	
	ret
adjustScore ENDP


;helper method that copies the current board into tempBoard so that ScoreBoard/Minimax can safely modify board
SaveBoardToTemp PROC uses ecx esi edi
	mov ecx, LENGTHOF board
	mov esi, OFFSET board ;the original board is our source to copy from
	mov edi, OFFSET tempBoard ;the temp board is our destination to copy to
	cld ;clear the direction flag so that we copy forward
	rep movsb ;move one byte at a time from board to tempBoard
	ret
SaveBoardToTemp ENDP

;helper method that restores the current board by copying from tempBoard so that ScoreBoard/Minimax can safely modify board
RestoreBoardFromTemp PROC uses ecx esi edi
	mov ecx, LENGTHOF board
	mov esi, OFFSET tempBoard ;the tempBoard is our source to copy from
	mov edi, OFFSET board ;the original board is our destination to copy to
	cld ;clear the direction flag so that we copy forward
	rep movsb ;move one byte at a time from tempBoard to board
	ret
RestoreBoardFromTemp ENDP

;Params: OFFSET of the board to score, the remaining depth, maximizing (a boolean telling us if we should look for the max or min score based on whose perspective we look from)
;Returns the column that gives the best worst-case outcome
Minimax PROC

	;Remember to treat the score as a signed integer!

Minimax ENDP

WinMain PROC

		call	Randomize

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

; Create the application's main window.
	INVOKE CreateWindowEx, 0, ADDR className,
	  ADDR WindowName,WS_OVERLAPPEDWINDOW,
	  CW_USEDEFAULT,CW_USEDEFAULT,520,500,NULL,NULL,hInstance,NULL
	mov hMainWnd,eax

INVOKE ShowWindow, hMainWnd, 1

; Begin the program's message-handling loop.
Message_Loop:
	; Get next message from the queue.
	INVOKE GetMessage, ADDR msg, NULL,NULL,NULL

	; Quit if no more messages.
	.IF eax == 0
	  jmp Exit_Program
	.ENDIF
	; Relay the message to the program's WinProc.

	cmp winner, 1
	jne CheckAIWin
	INVOKE MessageBox, NULL, ADDR infoMsgWin, ADDR captionWin, MB_ICONINFORMATION + MB_DEFBUTTON2
	exit
	CheckAIWin:
	cmp winner, 2
	jne StillPlaying
	INVOKE MessageBox, NULL, ADDR infoMsgLose, ADDR captionLose, MB_ICONINFORMATION + MB_DEFBUTTON2
	exit
	StillPlaying:
	cmp curMove, 1
	jne skipAIMove
	call AIMove
	skipAIMove:

	cmp curMove, 0
	jne skipUserMove
	call UserMove
	skipUserMove:

	INVOKE DispatchMessage, ADDR msg
    jmp Message_Loop


Exit_Program:
	  INVOKE ExitProcess,0
WinMain ENDP

UserMove PROC USES eax ebx ecx edx
	xor edx, edx
	mov dl, 'A'
	; Check if valid move
	xor eax, eax
	mov al, playerTarget
	cmp eax, 0
	jl UserMoveEnd
	cmp eax, 7
	jg UserMoveEnd

	xor ecx, ecx
	mov ecx, eax

	FindEmpty:
		cmp board[ecx], ' '
		je EmptyCell
		add ecx, 7
		jmp FindEmpty

	EmptyCell:
		cmp ecx, 41
		ja UserMoveEnd
		cmp		board[34+eax], ' '
		jne		UserMoveEnd
		mov board[ecx], dl

		mov playerTarget, 9
		mov curMove, 1
		mov needsRender, 1

	UserMoveEnd:
	ret
UserMove ENDP

AIMove PROC USES eax ebx ecx edx
	call GetAIMove
	mov esi, ecx ;column returned by GetAIMove
	mov edx, 'B' ;player piece

	call TestMove

	mov curMove, 0
	mov needsRender, 1
	ret
AIMove ENDP


PrintGrid PROC
	INVOKE CreatePen, PS_SOLID, 1, 00000000h
	mov hPen, eax

	INVOKE SelectObject, holder, hPen

	INVOKE MoveToEx, holder, 45, 50, 0
	INVOKE LineTo, holder, 45, 455
	INVOKE MoveToEx, holder, 105, 50, 0
	INVOKE LineTo, holder, 105, 455
	INVOKE MoveToEx, holder, 165, 50, 0
	INVOKE LineTo, holder, 165, 455
	INVOKE MoveToEx, holder, 225, 50, 0
	INVOKE LineTo, holder, 225, 455
	INVOKE MoveToEx, holder, 285, 50, 0
	INVOKE LineTo, holder, 285, 455
	INVOKE MoveToEx, holder, 345, 50, 0
	INVOKE LineTo, holder, 345, 455
	INVOKE MoveToEx, holder, 405, 50, 0
	INVOKE LineTo, holder, 405, 455
	INVOKE MoveToEx, holder, 465, 50, 0
	INVOKE LineTo, holder, 465, 455
	INVOKE MoveToEx, holder, 45, 455, 0
	INVOKE LineTo, holder, 465, 455

	INVOKE CreatePen, PS_SOLID, 45, 00000000h
	mov hPen, eax

	INVOKE SelectObject, holder, hPen

	INVOKE MoveToEx, holder, 25, 0, 0
	INVOKE LineTo, holder, 25, 500
	INVOKE MoveToEx, holder, 485, 0, 0
	INVOKE LineTo, holder, 485, 500

	ret
PrintGrid ENDP

PrintBoard PROC uses eax ebx ecx edx edi

	INVOKE CreatePen, PS_SOLID, 1, 0000FFFFh
	mov hPen, eax

	INVOKE SelectObject, holder, hPen

	mov ebx, 50  ; x coordinate
	mov edx, 400  ; y coordinate
	mov ecx, 0

	LoopBoard:
		cmp board[ecx],'A'
		jne skipa

			add ebx, 50
			mov holdX, ebx
			sub ebx, 50

			add edx, 50
			mov holdY, edx
			sub edx, 50

		push ecx
		push edx
		INVOKE CreatePen, PS_SOLID, 2, 000000FFh
		mov hPen, eax

		INVOKE SelectObject, holder, hPen
		pop edx
		pop ecx

		push ecx
		push edx
		INVOKE Ellipse, holder, ebx, edx, holdX, holdY
		pop edx
		pop ecx

		jmp cleanup

		skipa:
			cmp board[ecx],'B'
			jne cleanup

				add ebx, 50
				mov holdX, ebx
				sub ebx, 50

				add edx, 50
				mov holdY, edx
				sub edx, 50

			push ecx
			push edx
			INVOKE CreatePen, PS_SOLID, 2, 00FFFF00h
			mov hPen, eax

			INVOKE SelectObject, holder, hPen
			pop edx
			pop ecx

			push ecx
			push edx
			INVOKE Ellipse, holder, ebx, edx, holdX, holdY
			pop edx
			pop ecx

		cleanup:
			inc ecx
			
			cmp ecx, 41
			ja DonePrinting

			push edx

			xor edx, edx
			mov eax, ecx
			mov edi, 7
			div edi
			cmp edx, 0
			je ismod
			jmp notmod

			ismod:
				pop edx
				sub edx, 60
				mov ebx, 50
				jmp LoopBoard
			notmod:
				pop edx
				add ebx, 60

			jmp LoopBoard

	DonePrinting:
		ret
PrintBoard ENDP

;Checks to see if either player has 4 in a row.
;Returns a value in eax: A if player A has won, B if player B has won, and 0 if no player has won yet.
HasWon PROC USES eax ebx ecx edx esi

;Check if board is full
mov		ecx, 7
LoopCheckFull:
	cmp board[34+ecx], ' '
	je WinCheck ;board is not full
	loop LoopCheckFull

Draw:
	call	ClrScr
	mov		edx, OFFSET drawmsg
	call	WriteString
	mov		eax, 5000
	;call	Delay
	;exit

;Check for 4 in a row from each cell
WinCheck:
mov		ecx, 0

LoopCheckWin:
	mov		esi, ecx

	call	CheckRight
	cmp		al, 4
	je		AWins
	cmp		ah, 4
	je		BWins

	call	CheckUp
	cmp		al, 4
	je		AWins
	cmp		ah, 4
	je		BWins

	call	CheckDownRight
	cmp		al, 4
	je		AWins
	cmp		ah, 4
	je		BWins

	call	CheckUpRight
	cmp		al, 4
	je		AWins
	cmp		ah, 4
	je		BWins
	
	cmp		ecx, 41
	je		LoopCheckWinDone

	inc		ecx
	jmp		LoopCheckWin
	
	AWins:
		mov winner, 1
		ret

	BWins:
		mov winner, 2
		ret

	LoopCheckWinDone:
		ret
HasWon ENDP

CheckRight PROC uses esi ebx ecx edx
	xor ax, ax
	xor bx, bx

	;Starter index in esi
	;if cell mod 7 ever decreases, that means we wrapped to another row, and should stop counting
	mov eax, esi
	div cols ;remainder is in ah
	mov dh, ah ;store the original value in dh

	mov ecx, 4 ;loop at most 4 times
	LR:
	mov eax, esi
	div cols ;remainder is in ah
	cmp ah, dh ;if the new index is less than the original index mod 7, we jump to endCheck
	jb endCheck

	cmp board[esi], 'B'
	je incB
	cmp board[esi], 'A'
	jne endInc

	;ax is used for division, so increment bl/bh
	incA:
	inc bl
	jmp endInc

	incB:
	inc bh

	endInc:
	inc esi
	loop LR

	endCheck:
	mov ax, bx
	ret

CheckRight ENDP

CheckUpRight PROC uses ebx ecx edx esi 
	xor ax, ax
	xor bx, bx

	;Starter index in esi
	;if cell mod 7 ever decreases, that means we wrapped to another row, and should stop counting
	mov eax, esi
	div cols ;remainder is in ah
	mov dh, ah ;store the original value in dh

	mov ecx, 4 ;loop at most 4 times
	LR:
	mov eax, esi
	div cols ;remainder is in ah
	cmp ah, dh ;if the new index is less than the original index mod 7, we jump to endCheck
	jb endCheck

	cmp board[esi], 'B'
	je incB
	cmp board[esi], 'A'
	jne endInc

	;ax is used for division, so increment bl/bh
	incA:
	inc bl
	jmp endInc

	incB:
	inc bh

	endInc:
	add esi,8 ;move to the cell diagonally up
	loop LR

	endCheck:
	mov ax, bx
	ret
CheckUpRight ENDP

CheckDownRight PROC uses ebx ecx edx esi
	xor ax, ax
	xor bx, bx

	;Starter index in esi
	;if cell mod 7 ever decreases, that means we wrapped to another row, and should stop counting
	mov eax, esi
	div cols ;remainder is in ah
	mov dh, ah ;store the original value in dh

	mov ecx, 4 ;loop at most 4 times
	LR:
	mov eax, esi
	div cols ;remainder is in ah
	cmp ah, dh ;if the new index is less than the original index mod 7, we jump to endCheck
	jb endCheck

	cmp board[esi], 'B'
	je incB
	cmp board[esi], 'A'
	jne endInc

	;ax is used for division, so increment bl/bh
	incA:
	inc bl
	jmp endInc

	incB:
	inc bh

	endInc:

	sub esi, 6 ;move to the cell diagonally down right
	jc endCheck ;if carry flag is set, that indicates an underflow, so esi will no longer be a valid board cell
	loop LR

	endCheck:
	mov ax, bx
	ret
CheckDownRight ENDP

CheckUp PROC uses esi ebx ecx edx
	xor ax, ax

	;starter index in esi
	;check 4 cells
	mov ecx, 4
	LU:
	;if the index is outside the board, immediately jump to the end
	cmp esi, 41
	ja endCheck
	cmp board[esi], 'A'
	je incA
	cmp board[esi], 'B'
	je incB
	jmp endInc
	incA:
	inc al
	jmp endInc

	incB:
	inc ah

	endInc:
	add esi, 7
	loop LU

	endCheck:
	ret
CheckUp ENDP


WinProc PROC,
	hWnd:DWORD, localMsg:DWORD, wParam:DWORD, lParam:DWORD

	.IF localMsg == WM_LBUTTONDOWN		; mouse button?
		push eax
		mov eax, lParam
		; ax has x coord
		mov playerTarget, 9h  ; start off invalid
		cmp ax, 45
		jl doneComparing
		mov playerTarget, 0
		cmp ax, 105
		jl doneComparing
		mov playerTarget, 1
		cmp ax, 165
		jl doneComparing
		mov playerTarget, 2
		cmp ax, 225
		jl doneComparing
		mov playerTarget, 3
		cmp ax, 285
		jl doneComparing
		mov playerTarget, 4
		cmp ax, 345
		jl doneComparing
		mov playerTarget, 5
		cmp ax, 405
		jl doneComparing
		mov playerTarget, 6
		cmp ax, 465
		jl doneComparing
		mov playerTarget, 9h

		doneComparing:
		INVOKE InvalidateRect, hWnd, NULL, True
		INVOKE UpdateWindow, hWnd
		pop eax
	.ELSEIF localMsg == WM_PAINT
		INVOKE BeginPaint, hWnd, ADDR ps
		mov holder, eax
		CALL PrintGrid
		CALL PrintBoard
		INVOKE EndPaint, hWnd, ADDR ps

		cmp needsRender, 1
		jne Winprocskip
		INVOKE InvalidateRect, hWnd, NULL, True
		INVOKE UpdateWindow, hWnd
		call HasWon
		mov needsRender, 0
	.ELSE
		INVOKE DefWindowProc, hWnd, localMsg, wParam, lParam

		cmp needsRender, 1
		jne Winprocskip
		INVOKE InvalidateRect, hWnd, NULL, True
		INVOKE UpdateWindow, hWnd
		call HasWon
		mov needsRender, 0
	.ENDIF

	Winprocskip:
    ret

WinProc ENDP
END WinMain
