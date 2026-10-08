package careshare.care;

/**
 * chat_message — 대화 메시지
 * 연결 안에서 주고받는 메시지. 실시간 채팅이 아니라 저장 후 조회 방식이다.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class ChatMessageBean {

	private int msgNo;		// 메시지 번호
	private int linkNo;		// 연결 번호
	private String senderId;		// 보낸 회원
	private String content;		// 메시지 내용
	private String readYn;		// 상대방 읽음 여부 Y/N
	private String regDate;		// 보낸 일시
	private int fileNo;		// 첨부 파일 번호 (upload_file.file_no, use_kind = CHAT). 첨부가 없으면 0
	private String fileName;		// 첨부 파일의 원래 이름
	private int fileSize;		// 첨부 파일 크기(바이트)

	public int getMsgNo() { return msgNo; }
	public void setMsgNo(int msgNo) { this.msgNo = msgNo; }
	public int getLinkNo() { return linkNo; }
	public void setLinkNo(int linkNo) { this.linkNo = linkNo; }
	public String getSenderId() { return senderId; }
	public void setSenderId(String senderId) { this.senderId = senderId; }
	public String getContent() { return content; }
	public void setContent(String content) { this.content = content; }
	public String getReadYn() { return readYn; }
	public void setReadYn(String readYn) { this.readYn = readYn; }
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }
	public int getFileNo() { return fileNo; }
	public void setFileNo(int fileNo) { this.fileNo = fileNo; }
	public String getFileName() { return fileName; }
	public void setFileName(String fileName) { this.fileName = fileName; }
	public int getFileSize() { return fileSize; }
	public void setFileSize(int fileSize) { this.fileSize = fileSize; }
	/** 첨부가 이미지인지 (말풍선에 그림으로 보여 줄지) */
	public boolean isImage() { return fileNo > 0 && careshare.common.UploadPath.isImage(fileName); }
}
