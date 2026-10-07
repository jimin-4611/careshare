package careshare.chatbot;

import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * 모델이 쓴 답을 내보내기 전에 검사한다. 통과하지 못하면 안내서의 설명을 그대로 쓴다.
 *
 * 작은 모델(3B)은 안내서를 다시 쓰다가 ① 없는 말을 지어내거나 ② 글자를 잘못 쓰거나(희모, 온리기)
 * ③ 이미 안내서에 있는 내용인데 "모르겠습니다"를 붙이는 일이 있다. 이런 것을 모델 밖에서 걸러 낸다.
 *
 * (글자 조합으로 오타를 찾는 검사도 해 보았으나 "쓰려면", "연체가" 같은 정상 문장까지 걸러 내서 뺐다.
 *  오타는 걸러 내는 것보다 생기지 않게 하는 쪽이 낫다 → 기본 방식은 문장 고르기(answer.mode=extract).)
 */
public class AnswerGuard {

	private static final Pattern QUOTED = Pattern.compile("'([^']{1,40})'");
	private static final Pattern HANGUL = Pattern.compile("[가-힣]+");
	private static final Pattern CJK = Pattern.compile("[\\u4E00-\\u9FFF\\u3040-\\u30FF]");

	/** 검사해서 문제가 없으면 null, 문제가 있으면 그 이유를 돌려준다 */
	public synchronized String check(String out, GuideChunk top, String corpus, String question) {
		if (out == null || out.trim().length() < 15) return "답이 너무 짧음";
		if (out.contains("모르겠") || out.contains("안내서") || out.contains("[안내") || out.contains("죄송"))
			return "거절·안내서 언급이 섞임";
		if (CJK.matcher(out).find()) return "한자·일본어 글자가 섞임";
		if (out.length() > top.answer.length() * 2 + 80) return "안내서보다 너무 길게 씀";

		/* '...' 로 감싼 메뉴·버튼 이름은 이 안내(또는 안내서 전체)에 있는 것이어야 한다 */
		String own = norm(top.title + top.answer + stepText(top));
		String all = norm(corpus);
		Matcher m = QUOTED.matcher(out);
		while (m.find()) {
			String t = norm(m.group(1));
			if (!own.contains(t) && !all.contains(t)) return "없는 이름을 인용함 : " + m.group(1);
		}

		return null;
	}

	private String stepText(GuideChunk c) {
		StringBuilder sb = new StringBuilder();
		for (GuideChunk.Step st : c.steps) sb.append(st.text);
		return sb.toString();
	}

	private String norm(String s) { return s == null ? "" : s.replaceAll("\\s+", ""); }
}
