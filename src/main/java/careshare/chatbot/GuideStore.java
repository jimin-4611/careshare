package careshare.chatbot;

import java.io.BufferedReader;
import java.io.File;
import java.io.FileInputStream;
import java.io.InputStreamReader;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;

/**
 * 안내 문서(WEB-INF/chatbot/guide/*.md)를 읽어 조각으로 나누고, 질문과 맞는 조각을 찾는다.
 *
 * 찾는 방식 : 질문에 조각의 keywords 가 들어 있는지 센다. 긴 말일수록 점수가 높다.
 * (한국어는 '요청서를', '요청서가' 처럼 말끝이 바뀌므로 글자가 들어 있는지만 본다.)
 * 문서 파일을 고치면 다음 질문 때 자동으로 다시 읽는다 — 톰캣을 다시 켤 필요가 없다.
 */
public class GuideStore {

	/** 찾은 조각과 점수 */
	public static class Hit {
		public GuideChunk chunk;
		public int score;           // 키워드 점수
		public double sim = -1;     // 의미 검색(임베딩) 유사도 0~1, 쓰지 않았으면 -1
		public double fused = -1;   // 둘을 합친 점수
	}

	private File dir;
	private List<GuideChunk> chunks = new ArrayList<GuideChunk>();
	private long stamp = -1;

	public GuideStore(File dir) {
		this.dir = dir;
	}

	/** 문서가 바뀌었으면 다시 읽는다 */
	private synchronized void reloadIfChanged() {
		File[] files = (dir == null) ? null : dir.listFiles();
		if (files == null) { chunks = new ArrayList<GuideChunk>(); return; }

		long s = 0;
		for (File f : files) if (f.getName().endsWith(".md")) s += f.lastModified() + f.length();
		if (s == stamp) return;

		Arrays.sort(files);
		List<GuideChunk> list = new ArrayList<GuideChunk>();
		for (File f : files) {
			if (!f.getName().endsWith(".md")) continue;
			try { parse(f, list); }
			catch (Exception e) { System.out.println("[chatbot] 안내 문서를 읽지 못했습니다 " + f.getName() + " : " + e); }
		}
		chunks = list;
		stamp = s;
		System.out.println("[chatbot] 안내 문서 " + list.size() + "조각을 읽었습니다");
	}

	private void parse(File f, List<GuideChunk> out) throws Exception {
		GuideChunk cur = null;
		boolean inSteps = false;
		StringBuilder ans = new StringBuilder();

		try (BufferedReader br = new BufferedReader(new InputStreamReader(new FileInputStream(f), "UTF-8"))) {
			String line;
			while ((line = br.readLine()) != null) {
				if (line.startsWith("#") && !line.startsWith("## ")) continue;   // 설명 줄
				if (line.startsWith("## ")) {
					finish(cur, ans, out);
					cur = new GuideChunk();
					cur.title = line.substring(3).trim();
					cur.source = f.getName();
					ans.setLength(0);
					inSteps = false;
					continue;
				}
				if (cur == null) continue;

				if (line.startsWith("keywords:"))      { cur.keywords = splitList(line.substring(9)); inSteps = false; }
				else if (line.startsWith("roles:"))    { cur.roles    = splitList(line.substring(6)); inSteps = false; }
				else if (line.startsWith("examples:")) { cur.examples = splitBar(line.substring(9)); inSteps = false; }
				else if (line.startsWith("answer:"))   { ans.append(line.substring(7).trim()); inSteps = false; }
				else if (line.startsWith("steps:"))    { inSteps = true; }
				else if (inSteps && line.startsWith("- ")) {
					String[] a = line.substring(2).split("\\|", 3);
					if (a.length == 3) {
						GuideChunk.Step st = new GuideChunk.Step();
						st.page = a[0].trim();
						st.selector = a[1].trim();
						st.text = a[2].trim();
						cur.steps.add(st);
					}
				}
				else if (!inSteps && !line.trim().isEmpty() && ans.length() > 0) {
					ans.append(' ').append(line.trim());     // answer 가 여러 줄이면 이어 붙인다
				}
			}
		}
		finish(cur, ans, out);
	}

	private void finish(GuideChunk c, StringBuilder ans, List<GuideChunk> out) {
		if (c == null) return;
		c.answer = ans.toString().trim();
		if (!c.keywords.isEmpty() && !c.answer.isEmpty()) out.add(c);
	}

	/** 질문 예시는 쉼표가 들어갈 수 있어서 | 로 나눈다 */
	private List<String> splitBar(String s) {
		List<String> r = new ArrayList<String>();
		for (String t : s.split(java.util.regex.Pattern.quote("|"))) {
			t = t.trim();
			if (!t.isEmpty()) r.add(t);
		}
		return r;
	}

	private List<String> splitList(String s) {
		List<String> r = new ArrayList<String>();
		for (String t : s.split(",")) {
			t = t.trim();
			if (!t.isEmpty()) r.add(t);
		}
		return r;
	}

	/** 읽어 둔 조각 전체 (안내서가 바뀌었으면 다시 읽은 뒤) */
	public synchronized List<GuideChunk> all() {
		reloadIfChanged();
		return new ArrayList<GuideChunk>(chunks);
	}

	/** 안내서가 바뀌었는지 알아보는 표. 값이 달라지면 안내서가 바뀐 것이다 */
	public synchronized long stamp() {
		reloadIfChanged();
		return stamp;
	}

	/** 질문에 이 조각의 키워드가 얼마나 들어 있는지 (긴 말일수록 높다) */
	public int keywordScore(String question, GuideChunk c) {
		String q = normalize(question);
		int score = 0;
		for (String k : c.keywords) {
			String kk = normalize(k);
			if (kk.length() >= 2 && q.contains(kk)) score += kk.length();
		}
		return score;
	}

	/** 질문과 맞는 조각을 점수 높은 순으로 돌려준다. minScore 보다 낮은 것은 뺀다. */
	public List<Hit> search(String question, String role, int topK, int minScore) {
		reloadIfChanged();
		List<Hit> hits = new ArrayList<Hit>();

		for (GuideChunk c : chunks) {
			if (role != null && !c.matchesRole(role)) continue;     // 로그인 전(role == null)에는 모두 보여 준다
			int score = keywordScore(question, c);
			if (score >= minScore) {
				Hit h = new Hit();
				h.chunk = c;
				h.score = score;
				hits.add(h);
			}
		}

		Collections.sort(hits, (a, b) -> b.score - a.score);
		return hits.size() > topK ? new ArrayList<Hit>(hits.subList(0, topK)) : hits;
	}

	/** 안내서 전체에 나오는 글(제목·설명·단계 글·키워드). 모델이 쓴 문장이 안내서와 어긋나는지 볼 때 쓴다 */
	public synchronized String corpus() {
		reloadIfChanged();
		StringBuilder sb = new StringBuilder();
		for (GuideChunk c : chunks) {
			sb.append(c.title).append(' ').append(c.answer).append(' ');
			for (String k : c.keywords) sb.append(k).append(' ');
			for (String x : c.examples) sb.append(x).append(' ');
			for (GuideChunk.Step st : c.steps) sb.append(st.text).append(' ');
		}
		return sb.toString();
	}

	/** 공백을 없애고 소문자로 바꾼다 ('요청서 쓰기' 와 '요청서쓰기' 를 같게 본다) */
	private String normalize(String s) {
		return s == null ? "" : s.replaceAll("\\s+", "").toLowerCase();
	}
}
