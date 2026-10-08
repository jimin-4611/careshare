package careshare.chatbot;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * 안내서 조각을 의미 벡터로 바꿔 메모리에 두고, 질문과 얼마나 가까운지(코사인 유사도) 계산한다.
 *
 *   · 조각마다 벡터를 두 가지로 만든다.
 *       설명 벡터  : 제목·키워드·설명을 합친 글 (embed.doc 으로 고른다)
 *       예시 벡터  : 조각의 '질문 예시'(examples:) 하나하나. 질문끼리 비교하면 보통 더 정확하다.
 *   · 조각의 유사도 = embed.use 에 따라 doc(설명만) / examples(예시만) / both(둘 중 큰 값)
 *   · 벡터는 첫 질문(또는 서버가 켜질 때)에 한 번에 만든다. 안내서 파일이 바뀌면 다시 만든다.
 *   · 질문 벡터는 같은 질문이 또 오면 캐시에서 꺼낸다.
 *   · 벡터는 길이 1 로 맞춰 두었으므로 내적이 곧 코사인 유사도다.
 */
public class EmbeddingIndex {

	private OllamaClient ollama;
	private GuideStore store;
	private String docMode;
	private String use;

	private long builtStamp = Long.MIN_VALUE;
	private List<GuideChunk> chunks = new ArrayList<GuideChunk>();
	private float[][] docVecs = new float[0][];
	private List<float[][]> exVecs = new ArrayList<float[][]>();      // 조각마다 예시 벡터들 (없으면 길이 0)

	private final Map<String, float[]> qCache = new LinkedHashMap<String, float[]>(64, 0.75f, true) {
		private static final long serialVersionUID = 1L;
		protected boolean removeEldestEntry(Map.Entry<String, float[]> e) { return size() > 300; }
	};

	public EmbeddingIndex(OllamaClient ollama, GuideStore store, String docMode, String use) {
		this.ollama = ollama;
		this.store = store;
		this.docMode = docMode;
		this.use = use;
	}

	/**
	 * 조각 하나를 대표하는 글. 이 글을 설명 벡터로 바꾼다.
	 *   answer    : 제목 + 설명
	 *   answer_kw : 제목 + 키워드 + 설명
	 *   title     : 제목만
	 */
	static String docText(GuideChunk c, String mode) {
		if ("title".equals(mode)) return c.title;
		if ("answer_kw".equals(mode)) return c.title + ". " + String.join(", ", c.keywords) + ". " + c.answer;
		return c.title + ". " + c.answer;
	}

	private synchronized void ensureBuilt() throws Exception {
		long st = store.stamp();
		if (st == builtStamp && docVecs.length > 0) return;
		List<GuideChunk> cs = store.all();

		List<String> texts = new ArrayList<String>();
		for (GuideChunk c : cs) texts.add(docText(c, docMode));
		int nDoc = texts.size();
		if (!"doc".equals(use)) for (GuideChunk c : cs) texts.addAll(c.examples);

		float[][] all = embedInBatches(texts);
		float[][] docs = Arrays.copyOfRange(all, 0, nDoc);
		List<float[][]> ex = new ArrayList<float[][]>();
		int pos = nDoc, nEx = 0;
		for (GuideChunk c : cs) {
			int n = "doc".equals(use) ? 0 : c.examples.size();
			ex.add(Arrays.copyOfRange(all, pos, pos + n));
			pos += n;
			nEx += n;
		}
		chunks = cs;
		docVecs = docs;
		exVecs = ex;
		builtStamp = st;
		qCache.clear();
		System.out.println("[chatbot] 안내서 " + cs.size() + "조각 + 질문 예시 " + nEx + "개를 벡터로 만들었습니다 (doc=" + docMode + ", use=" + use + ")");
	}

	/** 한 번에 너무 많이 보내지 않게 나눠서 벡터로 만든다 */
	private float[][] embedInBatches(List<String> texts) throws Exception {
		List<float[]> out = new ArrayList<float[]>();
		for (int i = 0; i < texts.size(); i += 64) {
			float[][] part = ollama.embed(texts.subList(i, Math.min(texts.size(), i + 64)));
			out.addAll(Arrays.asList(part));
		}
		return out.toArray(new float[0][]);
	}

	private synchronized float[] queryVector(String q) throws Exception {
		String key = q.trim();
		float[] v = qCache.get(key);
		if (v == null) {
			v = ollama.embed(Arrays.asList(key))[0];
			qCache.put(key, v);
		}
		return v;
	}

	private static double dot(float[] a, float[] b) {
		double d = 0;
		for (int k = 0; k < a.length; k++) d += (double) a[k] * b[k];
		return d;
	}

	/** 질문과 모든 조각의 유사도. 조각이 읽은 순서대로 들어 있다 (GuideChunk 객체가 키) */
	public synchronized Map<GuideChunk, Double> similarities(String question) throws Exception {
		ensureBuilt();
		float[] q = queryVector(question);
		Map<GuideChunk, Double> out = new LinkedHashMap<GuideChunk, Double>();
		for (int i = 0; i < chunks.size(); i++) {
			double sDoc = dot(q, docVecs[i]);
			double sEx = -1;
			for (float[] e : exVecs.get(i)) sEx = Math.max(sEx, dot(q, e));
			double s;
			if ("examples".equals(use)) s = sEx >= 0 ? sEx : sDoc;      // 예시가 없는 조각은 설명으로 대신
			else if ("both".equals(use)) s = Math.max(sDoc, sEx);
			else s = sDoc;
			out.put(chunks.get(i), s);
		}
		return out;
	}
}
