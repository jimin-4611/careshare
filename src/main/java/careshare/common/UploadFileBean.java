package careshare.common;

/**
 * upload_file — 업로드 파일
 * 사진과 자격증 사본. 파일은 폴더에 두고 이름만 저장한다.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class UploadFileBean {

	private int fileNo;		// 파일 번호
	private String useKind;		// 용도 — PRODUCT / ITEM / RETURN / PROFILE / CERT / BOARD
	private int targetNo;		// 용도별 대상 번호
	private String originName;		// 업로드한 원본 파일명
	private String savedName;		// 서버에 저장된 파일명. 중복을 피해 앞에 시간값을 붙인다
	private int fileSize;		// 바이트 단위 크기
	private String regDate;		// 등록 일시

	public int getFileNo() { return fileNo; }
	public void setFileNo(int fileNo) { this.fileNo = fileNo; }
	public String getUseKind() { return useKind; }
	public void setUseKind(String useKind) { this.useKind = useKind; }
	public int getTargetNo() { return targetNo; }
	public void setTargetNo(int targetNo) { this.targetNo = targetNo; }
	public String getOriginName() { return originName; }
	public void setOriginName(String originName) { this.originName = originName; }
	public String getSavedName() { return savedName; }
	public void setSavedName(String savedName) { this.savedName = savedName; }
	public int getFileSize() { return fileSize; }
	public void setFileSize(int fileSize) { this.fileSize = fileSize; }
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }
}
