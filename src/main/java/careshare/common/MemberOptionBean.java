package careshare.common;

/**
 * member_option — 회원 선택 항목
 * 회원의 돌봄 대상(복수)과 관심 태그를 kind 로 구분해 한 테이블에 담는다.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class MemberOptionBean {

	private int optionNo;		// 일련번호
	private String memberId;		// 회원 아이디
	private String kind;		// TARGET(돌봄 대상) / INTEREST_TAG(관심 태그)
	private String codeValue;		// TARGET 일 때 SENIOR / DISABLED / INFANT / ETC
	private String tagCode;		// INTEREST_TAG 일 때 태그 코드
	private String etcText;		// 기타 직접 입력. 점수 계산에는 쓰지 않는다
	private String alarmYn;		// INTEREST_TAG 일 때만 사용. 태그별 알림 수신 여부 (MYP-08)

	/* ── 아래는 member_option 테이블의 컬럼이 아니다.
	      마이페이지(화면 22)에서 관심 태그의 이름을 함께 보여 주려고
	      tag 를 같이 읽어 담아 두는 자리다. MemberMgr.getOption() 으로 읽을 때만 값이 들어간다. ── */
	private String tagName;		// 태그 이름

	public int getOptionNo() { return optionNo; }
	public void setOptionNo(int optionNo) { this.optionNo = optionNo; }
	public String getMemberId() { return memberId; }
	public void setMemberId(String memberId) { this.memberId = memberId; }
	public String getKind() { return kind; }
	public void setKind(String kind) { this.kind = kind; }
	public String getCodeValue() { return codeValue; }
	public void setCodeValue(String codeValue) { this.codeValue = codeValue; }
	public String getTagCode() { return tagCode; }
	public void setTagCode(String tagCode) { this.tagCode = tagCode; }
	public String getEtcText() { return etcText; }
	public void setEtcText(String etcText) { this.etcText = etcText; }
	public String getAlarmYn() { return alarmYn; }
	public void setAlarmYn(String alarmYn) { this.alarmYn = alarmYn; }
	public String getTagName() { return tagName; }
	public void setTagName(String tagName) { this.tagName = tagName; }
}
