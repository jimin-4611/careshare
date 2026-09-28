package careshare.common;

/**
 * alarm — 알림
 * 사이트 내 알림 (NTF-02). 외부 푸시는 보내지 않는다.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class AlarmBean {

	private int alarmNo;		// 알림 번호
	private String memberId;		// 받는 회원
	private String alarmKind;		// 알림 종류. 기능 설계서 10장 참조
	private String content;		// 알림 문구
	private String linkUrl;		// 눌렀을 때 이동할 주소
	private String readYn;		// 읽음 여부 Y/N. 미확인 개수 집계에 쓴다 (NTF-03)
	private String regDate;		// 생성 일시

	public int getAlarmNo() { return alarmNo; }
	public void setAlarmNo(int alarmNo) { this.alarmNo = alarmNo; }
	public String getMemberId() { return memberId; }
	public void setMemberId(String memberId) { this.memberId = memberId; }
	public String getAlarmKind() { return alarmKind; }
	public void setAlarmKind(String alarmKind) { this.alarmKind = alarmKind; }
	public String getContent() { return content; }
	public void setContent(String content) { this.content = content; }
	public String getLinkUrl() { return linkUrl; }
	public void setLinkUrl(String linkUrl) { this.linkUrl = linkUrl; }
	public String getReadYn() { return readYn; }
	public void setReadYn(String readYn) { this.readYn = readYn; }
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }
}
