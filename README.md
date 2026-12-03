# cse3120-contest2

The Irvine library is required to run Connect4.asm. Ensure you have the library downloaded and configured properly.

To compile: move the Connect4.asm file into Visual Studio and go to Build > Build Solution. Then, you can Run and Debug the project. This project uses WinMain, so be sure to set your environment to Window & Linker to Console as learned in the labs.

To run: move Connect4.asm into Visual Studio, and click Debug > Start Debugging. The code is organized into blocks within a single file, which optimizes user experience simplifying setup. No other additional setup is needed. To play, click in one of the 7 columns to place a piece in that column. Various checks are in place to ensure your input is valid. You are "Player A" with red pieces, and you play against an AI opponent who is "Player B" with blue pieces. The objective of the game is to drop your pieces in such a way that four of them are in a row. The AI is of medium difficulty and will generally capitalize on any opening to win the game, but can be defeated with careful thinking.

You are encouraged to use the above compilation process, but an example of using ml.exe and the linker is added in backup_compile.bat if additional compilation scripts are needed. If you choose this method, you must modify the path to where you saved Connect4.asm and modify the example paths to include your correct project and username by replacing {your-username}.

## How to Play
1. You are the Red player. Click a column to drop a circle into it.
2. The AI is the Blue player. It plays after you move.
3. Match four of your circles in a row (horizontal, vertical, diagonal) to win!
