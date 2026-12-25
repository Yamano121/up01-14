package kosachev.dev.logistic.Calculate;

import java.io.*;
import java.nio.charset.StandardCharsets;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;

public class CalculateService {

    private static final int RATE = 80;
    private static final String HISTORY_FILE = "history.txt";
    private static final String LOG_FILE = "log.txt";

    private static final List<String> history = new ArrayList<>();

    static {
        loadHistory();
    }

    public static List<String> getHistory() {
        return history;
    }

    public static boolean inputAccepted(String party, String pallets, String days) {
        if (party == null || party.trim().isEmpty() ||
                pallets == null || pallets.trim().isEmpty() ||
                days == null || days.trim().isEmpty()) {
            return false;
        }
        try {
            int p = Integer.parseInt(pallets);
            int d = Integer.parseInt(days);
            return p > 0 && d > 0;
        } catch (NumberFormatException e) {
            return false;
        }
    }

    public static long lineTotal(String pallets, String days) {
        int p = Integer.parseInt(pallets);
        int d = Integer.parseInt(days);
        return (long) p * d * RATE;
    }

    public static String createString(String party, String pallets, String days, String employee) {
        String time = LocalDateTime.now().format(DateTimeFormatter.ofPattern("HH:mm"));
        String base = time + ", ";
        if (employee != null && !employee.trim().isEmpty()) {
            base += employee.trim() + ", ";
        }
        return base + party + ", " + pallets + ", " + days;
    }

    public static String showResult(String party, String pallets, String days, String employee) {
        long total = lineTotal(pallets, days);
        String record = createString(party, pallets, days, employee);
        String phrase = "Хранение начислено: " + total;

        history.add(record + " — " + phrase);
        saveHistory();
        writeLog("[INFO] " + record + " — " + phrase);

        return phrase;
    }

    public static String showReject(String party, String pallets, String days, String employee) {
        String record = createString(party, pallets, days, employee);
        writeLog("[ERROR] " + record + " — Ввод не принят");
        return "Ввод не принят";
    }

    public static void clearHistory() {
        history.clear();
        saveHistory();
        String time = LocalDateTime.now().format(DateTimeFormatter.ofPattern("HH:mm"));
        writeLog("[INFO] " + time + " История очищена");
    }

    public static List<String> getLogLines() {
        List<String> lines = new ArrayList<>();
        File file = new File(LOG_FILE);
        if (file.exists()) {
            try (BufferedReader br = new BufferedReader(
                    new InputStreamReader(new FileInputStream(file), StandardCharsets.UTF_8))) {
                String line;
                while ((line = br.readLine()) != null) {
                    if (!line.trim().isEmpty()) lines.add(line);
                }
            } catch (IOException e) {
                e.printStackTrace();
            }
        }
        return lines;
    }

    private static void loadHistory() {
        File file = new File(HISTORY_FILE);
        if (file.exists()) {
            try (BufferedReader br = new BufferedReader(
                    new InputStreamReader(new FileInputStream(file), StandardCharsets.UTF_8))) {
                String line;
                while ((line = br.readLine()) != null) {
                    if (!line.trim().isEmpty()) {
                        history.add(line);
                    }
                }
            } catch (IOException e) {
                e.printStackTrace();
            }
        }
    }

    private static void saveHistory() {
        try (BufferedWriter bw = new BufferedWriter(
                new OutputStreamWriter(new FileOutputStream(HISTORY_FILE), StandardCharsets.UTF_8))) {
            for (String line : history) {
                bw.write(line);
                bw.newLine();
            }
        } catch (IOException e) {
            e.printStackTrace();
        }
    }

    private static void writeLog(String logLine) {
        try (BufferedWriter bw = new BufferedWriter(
                new OutputStreamWriter(new FileOutputStream(LOG_FILE, true), StandardCharsets.UTF_8))) {
            bw.write(logLine);
            bw.newLine();
        } catch (IOException e) {
            e.printStackTrace();
        }
    }
}