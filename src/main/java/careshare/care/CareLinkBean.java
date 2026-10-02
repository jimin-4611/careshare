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

	/* ── 아래는 care_link 테이블의 컬럼이 아니다.
	      마이페이지(화면 22) 매칭 내역(MYP-09)에서 요청서와 돌보미를 함께 보여 주려고
	      care_request · member 를 같이 읽어 담아 두는 자리다.
	      MyPageMgr.listMatch() 로 읽을 때만 값이 들어간다. ── */
	private String caregiverName;		// 돌보미 이름. 매칭이 확정되기 전에는 가운데를 가린다
	private String targetType;		// 요청서의 돌봄 대상
	private String gu;		// 요청서의 구
	private String dayBit;		// 요청서의 요일
	private String startTime;		// 요청서의 시작 시각
	private String endTime;		// 요청서의 종료 시각
	private String requestStatus;		// 요청서 상태
	private int unreadCount;		// 상대가 보낸 읽지 않은 메시지 수
	private String lastMsg;		// 대화방 목록에서 보여 줄 마지막 메시지
	private String lastDate;		// 마지막 메시지 시각. 메시지가 없으면 연결 생성 시각
	private int rating;		// 요청서의 후기 평점. 0 이면 아직 후기가 없다 (대화방 종료 판단에 쓴다)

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
	public String getCaregiverName() { return caregiverName; }
	public void setCaregiverName(String caregiverName) { this.caregiverName = caregiverName; }
	public String getTargetType() { return targetType; }
	public void setTargetType(String targetType) { this.targetType = targetType; }
	public String getGu() { return gu; }
	public void setGu(String gu) { this.gu = gu; }
	public String getDayBit() { return dayBit; }
	public void setDayBit(String dayBit) { this.dayBit = dayBit; }
	public String getStartTime() { return startTime; }
	public void setStartTime(String startTime) { this.startTime = startTime; }
	public String getEndTime() { return endTime; }
	public void setEndTime(String endTime) { this.endTime = endTime; }
	public String getRequestStatus() { return requestStatus; }
	public void setRequestStatus(String requestStatus) { this.requestStatus = requestStatus; }
	public int getUnreadCount() { return unreadCount; }
	public void setUnreadCount(int unreadCount) { this.unreadCount = unreadCount; }
	public String getLastMsg() { return lastMsg; }
	public void setLastMsg(String lastMsg) { this.lastMsg = lastMsg; }
	public String getLastDate() { return lastDate; }
	public void setLastDate(String lastDate) { this.lastDate = lastDate; }
	public int getRating() { return rating; }
	public void setRating(int rating) { this.rating = rating; }
}
