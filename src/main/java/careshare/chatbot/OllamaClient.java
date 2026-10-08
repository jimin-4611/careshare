package careshare.chatbot;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;

/**
 * 로컬 LLM(Ollama) 호출 — /api/chat 에 질문을 보내고 답을 받는다.
 * 외부 라이브러리 없이 JDK 의 HttpClient 만 쓴다. JSON 은 필요한 만큼만 직접 만들고 읽는다.
 */
public class OllamaClient {

	private HttpClient http = HttpClient.newBuilder()
			.connectTimeout(Duration.ofSeconds(3))
			.build();

	private String url;
	private String model;
	private int numCtx;
	private int numPredict;
	private String keepAlive;
	private int timeoutSec;
	private double temperature;
	private String embedModel;
	private int embedTimeoutSec;
	private int numGpu;          // -1 이면 Ollama 가 알아서 정한다, 0 이면 CPU 로만

	public OllamaClient(ChatbotConfig cfg) {
		url         = cfg.str("ollama.url", "http://localhost:11434");
		model       = cfg.str("ollama.model", "qwen2.5:3b");
		numCtx      = cfg.num("ollama.num_ctx", 4096);
		numPredict  = cfg.num("ollama.num_predict", 300);
		keepAlive   = cfg.str("ollama.keep_alive", "30m");
		timeoutSec  = cfg.num("ollama.timeout.sec", 60);
		temperature = cfg.dbl("ollama.temperature", 0.2);
		numGpu      = cfg.num("ollama.num_gpu", -1);
		embedModel  = cfg.str("embed.model", "bge-m3");
		embedTimeoutSec = cfg.num("embed.timeout.sec", 180);
	}

	/** 시스템 지시와 사용자 질문을 보내고 모델의 답을 문자열로 돌려준다. 실패하면 예외를 던진다. */
	public String chat(String system, String user) throws Exception {
		return chat(system, user, numPredict);
	}

	/** maxTokens : 이번 호출에서 모델이 쓸 수 있는 최대 길이(토큰) */
	public String chat(String system, String user, int maxTokens) throws Exception {
		String body = "{"
			+ "\"model\":" + q(model) + ","
			+ "\"stream\":false,"
			+ "\"keep_alive\":" + q(keepAlive) + ","
			+ "\"options\":{\"num_ctx\":" + numCtx + ",\"num_predict\":" + maxTokens
			+ ",\"temperature\":" + temperature
			+ (numGpu >= 0 ? ",\"num_gpu\":" + numGpu : "") + "},"
			+ "\"messages\":["
			+ "{\"role\":\"system\",\"content\":" + q(system) + "},"
			+ "{\"role\":\"user\",\"content\":" + q(user) + "}"
			+ "]}";

		HttpRequest req = HttpRequest.newBuilder(URI.create(url + "/api/chat"))
			.timeout(Duration.ofSeconds(timeoutSec))
			.header("Content-Type", "application/json; charset=UTF-8")
			.POST(HttpRequest.BodyPublishers.ofString(body, StandardCharsets.UTF_8))
			.build();

		HttpResponse<String> res = http.send(req, HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
		if (res.statusCode() != 200)
			throw new Exception("Ollama 응답 " + res.statusCode() + " : " + res.body());

		String content = readContent(res.body());
		if (content == null) throw new Exception("Ollama 응답에서 답을 찾지 못했습니다");
		return content.trim();
	}


	/**
	 * 글을 의미 벡터로 바꾼다 (/api/embed). 글 하나당 벡터 하나(float 배열)를 같은 순서로 돌려준다.
	 * 벡터 길이를 1 로 맞춰(정규화) 두므로 두 벡터의 내적이 곧 코사인 유사도다.
	 */
	public float[][] embed(java.util.List<String> texts) throws Exception {
		StringBuilder in = new StringBuilder("[");
		for (int i = 0; i < texts.size(); i++) { if (i > 0) in.append(','); in.append(q(texts.get(i))); }
		in.append(']');
		String body = "{\"model\":" + q(embedModel) + ",\"input\":" + in
			+ ",\"keep_alive\":" + q(keepAlive)
			+ (numGpu >= 0 ? ",\"options\":{\"num_gpu\":" + numGpu + "}" : "") + "}";

		HttpRequest req = HttpRequest.newBuilder(URI.create(url + "/api/embed"))
			.timeout(Duration.ofSeconds(embedTimeoutSec))
			.header("Content-Type", "application/json; charset=UTF-8")
			.POST(HttpRequest.BodyPublishers.ofString(body, StandardCharsets.UTF_8))
			.build();
		HttpResponse<String> res = http.send(req, HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
		if (res.statusCode() != 200) throw new Exception("임베딩 응답 " + res.statusCode() + " : " + res.body());
		return readEmbeddings(res.body(), texts.size());
	}

	/** {"embeddings":[[..],[..]]} 를 읽는다 */
	static float[][] readEmbeddings(String json, int expect) throws Exception {
		int k = json.indexOf("\"embeddings\"");
		if (k < 0) throw new Exception("응답에 embeddings 가 없습니다");
		int i = json.indexOf('[', k);          // 바깥 [
		java.util.List<float[]> rows = new java.util.ArrayList<float[]>();
		i++;
		while (i < json.length()) {
			char c = json.charAt(i);
			if (c == '[') {
				int j = json.indexOf(']', i);
				String[] nums = json.substring(i + 1, j).split(",");
				float[] v = new float[nums.length];
				double norm = 0;
				for (int n = 0; n < nums.length; n++) { v[n] = Float.parseFloat(nums[n].trim()); norm += (double) v[n] * v[n]; }
				norm = Math.sqrt(norm);
				if (norm > 0) for (int n = 0; n < v.length; n++) v[n] /= norm;
				rows.add(v);
				i = j + 1;
			} else if (c == ']') {
				break;
			} else i++;
		}
		if (rows.size() != expect) throw new Exception("임베딩 개수가 다릅니다 : " + rows.size() + " / " + expect);
		return rows.toArray(new float[0][]);
	}

	/** {"message":{"role":"assistant","content":"..."}} 에서 content 값을 꺼낸다 */
	static String readContent(String json) {
		int m = json.indexOf("\"message\"");
		if (m < 0) return null;
		int k = json.indexOf("\"content\"", m);
		if (k < 0) return null;
		int i = json.indexOf(':', k) + 1;
		while (i < json.length() && json.charAt(i) != '"') i++;
		i++;

		StringBuilder sb = new StringBuilder();
		while (i < json.length()) {
			char c = json.charAt(i++);
			if (c == '"') return sb.toString();
			if (c != '\\') { sb.append(c); continue; }
			char n = json.charAt(i++);
			switch (n) {
				case 'n': sb.append('\n'); break;
				case 't': sb.append('\t'); break;
				case 'r': sb.append('\r'); break;
				case 'b': sb.append('\b'); break;
				case 'f': sb.append('\f'); break;
				case 'u': sb.append((char) Integer.parseInt(json.substring(i, i + 4), 16)); i += 4; break;
				default:  sb.append(n);      // \" \\ \/
			}
		}
		return null;
	}

	/** 문자열을 JSON 문자열로 (따옴표 포함) */
	static String q(String s) {
		StringBuilder sb = new StringBuilder("\"");
		for (int i = 0; i < s.length(); i++) {
			char c = s.charAt(i);
			switch (c) {
				case '"':  sb.append("\\\""); break;
				case '\\': sb.append("\\\\"); break;
				case '\n': sb.append("\\n");  break;
				case '\r': sb.append("\\r");  break;
				case '\t': sb.append("\\t");  break;
				default:
					if (c < 0x20) sb.append(String.format("\\u%04x", (int) c));
					else sb.append(c);
			}
		}
		return sb.append('"').toString();
	}
}
