package careshare.care;

/**
 * care_link — 연결
 * 하나의 요청서를 두고 보호자와 돌보미 한 쌍 사이에 생기는 관계. 대화방과 제안을 함께 담는다.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class CareLinkBean {

	private int linkNo;		// 연결 번호
	private int requestNo;		// 요청서 번호
	private String caregiverId;		// 돌보미 아이디
	private String startedBy;		// USER(보호자가 시작) / CAREGIVER(돌보미가 시작)
	private String status;		// CHAT / OFFERED / ACCEPTED / REJECTED / CLOSED
	private String offerStart;		// 제안한 시작일
	private String offerEnd;		// 제안한 종료일
	private int offerPay;		// 제안한 시간당 금액(원)
	private String offerMsg;		// 제안 메시지
	private String offerDate;		// 제안 전송 일시
	private String replyDate;		// 수락·거절 일시
	private String regDate;		// 연결 생성 일시

	public int getLinkNo() { return linkNo; }
	public void setLinkNo(int linkNo) { this.linkNo = linkNo; }
	public int getRequestNo() { return requestNo; }
	public void setRequestNo(int requestNo) { this.requestNo = requestNo; }
	public String getCaregiverId() { return caregiverId; }
	public void setCaregiverId(String caregiverId) { this.caregiverId = caregiverId; }
	public String getStartedBy() { return startedBy; }
	public void setStartedBy(String startedBy) { this.startedBy = startedBy; }
	public String getStatus() { return status; }
	public void setStatus(String status) { this.status = status; }
	public String getOfferStart() { return offerStart; }
	public void setOfferStart(String offerStart) { this.offerStart = offerStart; }
	public String getOfferEnd() { return offerEnd; }
	public void setOfferEnd(String offerEnd) { this.offerEnd = offerEnd; }
	public int getOfferPay() { return offerPay; }
	public void setOfferPay(int offerPay) { this.offerPay = offerPay; }
	public String getOfferMsg() { return offerMsg; }
	public void setOfferMsg(String offerMsg) { this.offerMsg = offerMsg; }
	public String getOfferDate() { return offerDate; }
	public void setOfferDate(String offerDate) { this.offerDate = offerDate; }
	public String getReplyDate() { return replyDate; }
	public void setReplyDate(String replyDate) { this.replyDate = replyDate; }
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }
}
