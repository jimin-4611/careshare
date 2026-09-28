package careshare.community;

/**
 * answer — 답변
 * 질문과 답변 게시판의 답변. 답변에 대한 답변은 두지 않는다.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class AnswerBean {

	private int answerNo;		// 답변 번호
	private int boardNo;		// 질문 게시글 번호
	private String memberId;		// 작성자. 이용자·돌보미·기관 모두 가능
	private String content;		// 답변 내용
	private int refBoardNo;		// 첨부한 본인 인증 후기 글 번호 (CMU-16)
	private String pickYn;		// 채택 여부 Y/N
	private String regDate;		// 작성 일시

	/* ── 아래는 answer 테이블의 컬럼이 아니다.
	      커뮤니티 홈의 "이번 주 답변을 많이 하신 분" 에서 쓴다.
	      BoardMgr.listTopAnswerer() 로 읽을 때만 값이 들어간다. ── */
	private String writerName;		// 이름. 가운데를 가린 것
	private String writerType;		// 회원 유형 USER / CAREGIVER / AGENCY
	private int answerCount;		// 기간 안에 쓴 답변 수

	public int getAnswerNo() { return answerNo; }
	public void setAnswerNo(int answerNo) { this.answerNo = answerNo; }
	public int getBoardNo() { return boardNo; }
	public void setBoardNo(int boardNo) { this.boardNo = boardNo; }
	public String getMemberId() { return memberId; }
	public void setMemberId(String memberId) { this.memberId = memberId; }
	public String getContent() { return content; }
	public void setContent(String content) { this.content = content; }
	public int getRefBoardNo() { return refBoardNo; }
	public void setRefBoardNo(int refBoardNo) { this.refBoardNo = refBoardNo; }
	public String getPickYn() { return pickYn; }
	public void setPickYn(String pickYn) { this.pickYn = pickYn; }
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }
	public String getWriterName() { return writerName; }
	public void setWriterName(String writerName) { this.writerName = writerName; }
	public String getWriterType() { return writerType; }
	public void setWriterType(String writerType) { this.writerType = writerType; }
	public int getAnswerCount() { return answerCount; }
	public void setAnswerCount(int answerCount) { this.answerCount = answerCount; }
}
