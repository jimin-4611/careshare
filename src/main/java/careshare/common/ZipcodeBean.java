package careshare.common;

/**
 * zipcode — 우편번호
 * 주소 입력 시 도로명으로 검색한다 (MEM-03). 부산 자료만 보유한다.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class ZipcodeBean {

	private int zipNo;		// 일련번호
	private String zipcode;		// 우편번호
	private String area1;		// 시·도
	private String area2;		// 구·군
	private String area3;		// 도로명. 검색 키워드

	public int getZipNo() { return zipNo; }
	public void setZipNo(int zipNo) { this.zipNo = zipNo; }
	public String getZipcode() { return zipcode; }
	public void setZipcode(String zipcode) { this.zipcode = zipcode; }
	public String getArea1() { return area1; }
	public void setArea1(String area1) { this.area1 = area1; }
	public String getArea2() { return area2; }
	public void setArea2(String area2) { this.area2 = area2; }
	public String getArea3() { return area3; }
	public void setArea3(String area3) { this.area3 = area3; }
}
