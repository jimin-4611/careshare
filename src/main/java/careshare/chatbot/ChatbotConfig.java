package careshare.chatbot;

import java.io.File;
import java.io.FileInputStream;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.util.Properties;

/**
 * 챗봇 설정 — WEB-INF/chatbot/chatbot.properties 를 읽는다.
 * 파일이 없거나 값이 빠져 있으면 아래 기본값을 쓴다.
 */
public class ChatbotConfig {

	private Properties p = new Properties();

	public ChatbotConfig(File propFile) {
		if (propFile != null && propFile.isFile()) {
			try (InputStream in = new FileInputStream(propFile);
			     InputStreamReader r = new InputStreamReader(in, "UTF-8")) {
				p.load(r);
			} catch (Exception e) {
				System.out.println("[chatbot] 설정 파일을 읽지 못했습니다. 기본값을 씁니다 : " + e);
			}
		}
	}

	/** 시험할 때 설정값을 바꾼다 (설정 파일은 건드리지 않는다) */
	public void set(String key, String value) {
		p.setProperty(key, value);
	}

	public String str(String key, String def) {
		String v = p.getProperty(key);
		return (v == null || v.trim().isEmpty()) ? def : v.trim();
	}

	public int num(String key, int def) {
		try { return Integer.parseInt(str(key, "")); } catch (Exception e) { return def; }
	}

	public double dbl(String key, double def) {
		try { return Double.parseDouble(str(key, "")); } catch (Exception e) { return def; }
	}
}
