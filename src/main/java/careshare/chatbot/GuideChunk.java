package careshare.chatbot;

import java.util.ArrayList;
import java.util.List;

/** 안내 문서의 한 조각 ('## 제목' 하나) */
public class GuideChunk {

	/** 어디를 누르는지 한 단계 */
	public static class Step {
		public String page;      // 이 단계를 보여 줄 화면 주소 (예 /care/home.jsp)
		public String selector;  // 강조할 요소 (CSS 선택자)
		public String text;      // 말풍선에 쓸 설명
	}

	public String title;
	public List<String> keywords = new ArrayList<String>();
	public List<String> roles = new ArrayList<String>();
	public List<String> examples = new ArrayList<String>();   // 이 안내를 찾는 사람이 할 법한 질문 예시 (의미 검색에서 질문끼리 비교한다)
	public String answer = "";
	public List<Step> steps = new ArrayList<Step>();
	public String source;        // 어느 파일에서 읽었는지

	/** 이 회원 유형에게 맞는 안내인가 (roles 에 ALL 이 있거나 비어 있으면 모두에게) */
	public boolean matchesRole(String role) {
		if (roles.isEmpty()) return true;
		if (roles.contains("ALL")) return true;
		return role != null && roles.contains(role);
	}
}
