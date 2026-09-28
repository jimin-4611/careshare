package careshare.care;

/**
 * request_option — 요청서 선택 항목
 * 요청서의 필요한 도움과 상황 태그.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class RequestOptionBean {

	private int optionNo;		// 일련번호
	private int requestNo;		// 요청서 번호
	private String kind;		// HELP(필요한 도움) / SITUATION(상황 태그)
	private String codeValue;		// HELP 일 때 도움 항목 코드
	private String tagCode;		// SITUATION 일 때 태그 코드
	private String etcText;		// 기타 직접 입력

	public int getOptionNo() { return optionNo; }
	public void setOptionNo(int optionNo) { this.optionNo = optionNo; }
	public int getRequestNo() { return requestNo; }
	public void setRequestNo(int requestNo) { this.requestNo = requestNo; }
	public String getKind() { return kind; }
	public void setKind(String kind) { this.kind = kind; }
	public String getCodeValue() { return codeValue; }
	public void setCodeValue(String codeValue) { this.codeValue = codeValue; }
	public String getTagCode() { return tagCode; }
	public void setTagCode(String tagCode) { this.tagCode = tagCode; }
	public String getEtcText() { return etcText; }
	public void setEtcText(String etcText) { this.etcText = etcText; }
}
