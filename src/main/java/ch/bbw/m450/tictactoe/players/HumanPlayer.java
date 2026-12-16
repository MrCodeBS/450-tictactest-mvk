package ch.bbw.m450.tictactoe.players;

import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.Scanner;

import ch.bbw.m450.tictactoe.TicTacToeMain;
import ch.bbw.m450.tictactoe.TicTacToePlayer;

/**
 * Human player taking input from stdin (or a custom InputStream / Scanner for testing).
 */
public class HumanPlayer implements TicTacToePlayer {

	/**
	 * The player closed the input (e.g. Ctrl+D in the web console). Subclass of IllegalStateException
	 * so existing callers keep working, but main() can end the game gracefully.
	 */
	public static class NoMoreInputException extends IllegalStateException {
		public NoMoreInputException() {
			super("No input available for HumanPlayer");
		}
	}

	private final Scanner scanner;

	public HumanPlayer() {
		this(System.in);
	}

	public HumanPlayer(InputStream in) {
		this(new Scanner(in, StandardCharsets.UTF_8));
	}

	public HumanPlayer(Scanner scanner) {
		this.scanner = scanner;
	}

	@Override
	public int play(Stone[] board, Stone colorToPlay) {
		while (true) {
			System.out.println(TicTacToeMain.toString(board) + "Wohin setzt du dein " + (colorToPlay == Stone.CROSS ? "X" : "O") + "? (0-8): ");
			if (!scanner.hasNextLine()) {
				throw new NoMoreInputException();
			}
			String line = scanner.nextLine().trim();
			try {
				int move = Integer.parseInt(line);
				if (move >= 0 && move < TicTacToeMain.BOARD_SIZE && board[move] == null) {
					return move;
				}
				if (move >= 0 && move < TicTacToeMain.BOARD_SIZE) {
					System.out.println("Position " + move + " is already occupied. Choose another field.");
				} else {
					System.out.println("Invalid position: " + move + ". Must be between 0 and 8.");
				}
			} catch (NumberFormatException e) {
				System.out.println("Invalid input '" + line + "'. Please enter a valid number (0-8).");
			}
		}
	}
}
