package careshare.care;

/**
 * caregiver_option — 돌보미 선택 항목
 * 돌볼 수 있는 대상·업무·활동 지역·자격·경험 태그를 kind 로 구분해 담는다.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class CaregiverOptionBean {

	private int optionNo;		// 일련번호
	private String memberId;		// 돌보미 아이디
	private String kind;		// TARGET / TASK / REGION / CERT / EXP
	private String codeValue;		// TARGET·TASK·REGION·CERT 의 값. REGION 은 구 이름
	private String tagCode;		// EXP 일 때 경험 상황 태그
	private String etcText;		// 기타 직접 입력
	private int expCount;		// EXP 일 때 해당 상황의 돌봄 완료 횟수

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
	public int getExpCount() { return expCount; }
	public void setExpCount(int expCount) { this.expCount = expCount; }
}
