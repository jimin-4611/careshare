package careshare.care;

import careshare.common.DBConnectionMgr;
import careshare.common.TagBean;
import careshare.common.TagMgr;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.Statement;
import java.util.Vector;

/**
 * 돌봄 요청서 — 케어 ① (팀장) 담당
 *
 * 기능 : MAT-01 ~ MAT-03, MAT-14, MYP-09 (요청서 조회 · 저장 · 취소), CGV-08 (열린 요청서)
 * 테이블 : care_request, request_option
 *
 * 작성 규칙은 careshare.common.MemberMgr 와 같다. 그쪽을 먼저 본다.
 *
 * 한 가지만 다르다. insertRequest 는 넣은 뒤 생긴 번호를 bean 에 담아 준다.
 * 요청서를 저장하자마자 추천을 돌려야 하는데, 번호를 모르면 돌릴 수가 없다.
 * 반환 타입은 규칙대로 void 그대로 두고, 값은 bean 으로 돌려주는 방식이다.
 */
public class RequestMgr {

	private DBConnectionMgr pool;

	public RequestMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	/**
	 * 요청서를 넣는다. 넣고 나면 bean.getRequestNo() 로 번호를 꺼낼 수 있다.
	 *
	 *   RequestMgr mgr = new RequestMgr();
	 *   mgr.insertRequest(bean);
	 *   mgr.insertOption(bean.getRequestNo(), "HELP", helpArr);
	 *   new RecommendMgr().makeRecommend(bean.getRequestNo());
	 */
	public void insertRequest(CareRequestBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "insert into care_request"
			    + " (member_id, target_type, target_etc, age_range, target_gender,"
			    + "  mobility, mobility_etc, gu, dong, care_type, care_type_etc,"
			    + "  start_date, end_date, day_bit, start_time, end_time,"
			    + "  pay, pay_nego, pref_gender, pref_cert, etc_condition, situation, offer_yn)"
			    + " values (?,?,?,?,?, ?,?,?,?,?,?, ?,?,?,?,?, ?,?,?,?,?,?,?)";
			pstmt = con.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS);
			pstmt.setString( 1, bean.getMemberId());
			pstmt.setString( 2, bean.getTargetType());
			pstmt.setString( 3, bean.getTargetEtc());
			pstmt.setString( 4, bean.getAgeRange());
			pstmt.setString( 5, bean.getTargetGender());
			pstmt.setString( 6, bean.getMobility());
			pstmt.setString( 7, bean.getMobilityEtc());
			pstmt.setString( 8, bean.getGu());
			pstmt.setString( 9, bean.getDong());
			pstmt.setString(10, bean.getCareType());
			pstmt.setString(11, bean.getCareTypeEtc());
			pstmt.setString(12, bean.getStartDate());
			pstmt.setString(13, bean.getEndDate());       // 하루 형태면 null 이 들어간다
			pstmt.setString(14, bean.getDayBit());
			pstmt.setString(15, bean.getStartTime());
			pstmt.setString(16, bean.getEndTime());
			pstmt.setInt(   17, bean.getPay());
			pstmt.setString(18, bean.getPayNego());
			pstmt.setString(19, bean.getPrefGender());
			pstmt.setString(20, bean.getPrefCert());
			pstmt.setString(21, bean.getEtcCondition());
			pstmt.setString(22, bean.getSituation());
			pstmt.setString(23, bean.getOfferYn());
			pstmt.executeUpdate();

			/* 방금 생긴 번호를 bean 에 담아 둔다 */
			rs = pstmt.getGeneratedKeys();
			if (rs.next()) bean.setRequestNo(rs.getInt(1));

		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
	}

	/**
	 * 필요한 도움(HELP) 처럼 여러 개를 고르는 값을 넣는다.
	 * kind : HELP = 필요한 도움 · SITUATION = 상황 태그
	 * SITUATION 은 태그 코드이므로 tag_code 칸에 넣는다.
	 */
	public void insertOption(int requestNo, String kind, String[] values) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		if (values == null) return;

		try {
			con = pool.getConnection();
			TagMgr tagMgr = new TagMgr();
			if ("SITUATION".equals(kind)) {
				sql = "insert into request_option (request_no, kind, tag_code) values (?,?,?)";
			} else {
				sql = "insert into request_option (request_no, kind, code_value) values (?,?,?)";
			}
			pstmt = con.prepareStatement(sql);
			// 활성 상태인 태그만 요청서에 신규 연결 (10월2일21시수정)
			for (int i = 0; i < values.length; i++) {
				if ("SITUATION".equals(kind)) {
					TagBean tag = tagMgr.getTag(values[i]);
					if (tag == null || !"Y".equals(tag.getUseYn())) continue;
				}
				pstmt.setInt(   1, requestNo);
				pstmt.setString(2, kind);
				pstmt.setString(3, values[i]);
				pstmt.executeUpdate();
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 필요한 도움 "기타" 에 직접 적은 말을 넣는다 (10월 6일 추가).
	 * insertOption 으로 "기타" 줄을 넣은 다음에 부른다. 그 줄의 etc_text 칸에 들어간다.
	 * 비어 있으면 null 로 둔다.
	 */
	public void updateHelpEtc(int requestNo, String etcText) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update request_option set etc_text = ?"
			    + " where request_no = ? and kind = 'HELP' and code_value = '기타'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, (etcText == null || "".equals(etcText.trim())) ? null : etcText.trim());
			pstmt.setInt(   2, requestNo);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/** 필요한 도움 "기타" 에 적은 말. 없으면 빈 문자열 (10월 6일 추가) */
	public String getHelpEtc(int requestNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		String etc = "";

		try {
			con = pool.getConnection();
			sql = "select etc_text from request_option"
			    + " where request_no = ? and kind = 'HELP' and code_value = '기타'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			rs = pstmt.executeQuery();
			if (rs.next() && rs.getString(1) != null) etc = rs.getString(1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return etc;
	}

	/** 요청서 한 건을 읽는다. 없으면 null */
	public CareRequestBean getRequest(int requestNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		CareRequestBean bean = null;

		try {
			con = pool.getConnection();
			sql = "select * from care_request where request_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			rs = pstmt.executeQuery();
			if (rs.next()) bean = bind(rs);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	/**
	 * 내가 쓴 요청서 목록.
	 *   status 가 null 이면 전부
	 *   "OPEN" 이면 진행 중인 것만 (모집 중 · 매칭됨)
	 *   그 밖에는 그 상태인 것만
	 *
	 * "OPEN" 을 따로 둔 이유 : 돌봄 찾기 홈과 마이페이지 위쪽에서는 끝난 요청서를
	 * 보여 줄 까닭이 없다. 그렇다고 RECRUIT 와 MATCHED 를 두 번 읽으면 DB 를
	 * 두 번 오가게 된다.
	 */
	public Vector<CareRequestBean> listByMember(String memberId, String status) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<CareRequestBean> vlist = new Vector<CareRequestBean>();

		try {
			con = pool.getConnection();
			if (status == null || "".equals(status)) {
				sql = "select * from care_request where member_id = ? order by 1 desc";
				pstmt = con.prepareStatement(sql);
				pstmt.setString(1, memberId);
			} else if ("OPEN".equals(status)) {
				sql = "select * from care_request where member_id = ?"
				    + "   and status in ('RECRUIT', 'MATCHED')"
				    + " order by 1 desc";
				pstmt = con.prepareStatement(sql);
				pstmt.setString(1, memberId);
			} else {
				sql = "select * from care_request where member_id = ? and status = ? order by 1 desc";
				pstmt = con.prepareStatement(sql);
				pstmt.setString(1, memberId);
				pstmt.setString(2, status);
			}
			rs = pstmt.executeQuery();
			while (rs.next()) vlist.addElement(bind(rs));
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/**
	 * 지금 열려 있는 요청서 수 (CGV-08).
	 * 돌보미에게 "볼 만한 일이 이만큼 있다" 를 보여 줄 때 쓴다.
	 * listOpen 과 같은 조건이어야 한다. 숫자를 눌러 들어갔는데 목록이 비어 있으면
	 * 안 되기 때문이다.
	 */
	public int countOpen() {
		return countOpen(null);
	}

	/** 열린 요청서 수. exceptId 가 있으면 그 회원이 쓴 요청서는 뺀다 (요청서 목록 화면과 같은 기준, 10월 8일 추가) */
	public int countOpen(String exceptId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*) from care_request"
			    + " where status = 'RECRUIT' and offer_yn = 'Y'"
			    + (exceptId != null ? " and member_id != ?" : "");
			pstmt = con.prepareStatement(sql);
			if (exceptId != null) pstmt.setString(1, exceptId);
			rs = pstmt.executeQuery();
			if (rs.next()) count = rs.getInt(1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return count;
	}

	/**
	 * 돌보미가 보는 열린 요청서 목록 (CGV-08).
	 * 모집 중이면서 먼저 제안을 받겠다고 한 것만 보여 준다.
	 * gu 나 targetType 이 null 이면 그 조건은 빼고 찾는다.
	 */
	public Vector<CareRequestBean> listOpen(String gu, String targetType, String tagCode) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<CareRequestBean> vlist = new Vector<CareRequestBean>();

		try {
			con = pool.getConnection();
			sql = "select r.* from care_request r"
			    + " where r.status = 'RECRUIT'"
			    + "   and r.offer_yn = 'Y'";
			if (gu         != null && !"".equals(gu))         sql += " and r.gu = ?";
			if (targetType != null && !"".equals(targetType)) sql += " and r.target_type = ?";
			if (tagCode    != null && !"".equals(tagCode))
				sql += " and exists (select 1 from request_option o"
				    +  "             where o.request_no = r.request_no"
				    +  "               and o.kind = 'SITUATION' and o.tag_code = ?)";
			sql += " order by 1 desc";

			pstmt = con.prepareStatement(sql);
			int k = 1;
			if (gu         != null && !"".equals(gu))         pstmt.setString(k++, gu);
			if (targetType != null && !"".equals(targetType)) pstmt.setString(k++, targetType);
			if (tagCode    != null && !"".equals(tagCode))    pstmt.setString(k++, tagCode);

			rs = pstmt.executeQuery();
			while (rs.next()) vlist.addElement(bind(rs));
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** 요청서에 딸린 여러 개짜리 값을 읽는다 (HELP / SITUATION) */
	public Vector<String> getOption(int requestNo, String kind) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<String> vlist = new Vector<String>();

		try {
			con = pool.getConnection();
			sql = "select code_value, tag_code from request_option where request_no = ? and kind = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(   1, requestNo);
			pstmt.setString(2, kind);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				vlist.addElement("SITUATION".equals(kind)
					? rs.getString("tag_code") : rs.getString("code_value"));
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/**
	 * 요청서를 고친다.
	 * 고친 뒤에는 추천을 반드시 다시 돌려야 한다. 조건이 바뀌었기 때문이다.
	 * 그 일은 화면(Proc)에서 RecommendMgr.makeRecommend 를 불러서 한다.
	 */
	public void updateRequest(CareRequestBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update care_request"
			    + "   set target_type=?, target_etc=?, age_range=?, target_gender=?,"
			    + "       mobility=?, mobility_etc=?, gu=?, dong=?,"
			    + "       care_type=?, care_type_etc=?, start_date=?, end_date=?,"
			    + "       day_bit=?, start_time=?, end_time=?,"
			    + "       pay=?, pay_nego=?, pref_gender=?, pref_cert=?,"
			    + "       etc_condition=?, situation=?, offer_yn=?"
			    + " where request_no=? and member_id=?";     // 남의 요청서를 못 고치게 아이디도 본다
			pstmt = con.prepareStatement(sql);
			pstmt.setString( 1, bean.getTargetType());
			pstmt.setString( 2, bean.getTargetEtc());
			pstmt.setString( 3, bean.getAgeRange());
			pstmt.setString( 4, bean.getTargetGender());
			pstmt.setString( 5, bean.getMobility());
			pstmt.setString( 6, bean.getMobilityEtc());
			pstmt.setString( 7, bean.getGu());
			pstmt.setString( 8, bean.getDong());
			pstmt.setString( 9, bean.getCareType());
			pstmt.setString(10, bean.getCareTypeEtc());
			pstmt.setString(11, bean.getStartDate());
			pstmt.setString(12, bean.getEndDate());
			pstmt.setString(13, bean.getDayBit());
			pstmt.setString(14, bean.getStartTime());
			pstmt.setString(15, bean.getEndTime());
			pstmt.setInt(   16, bean.getPay());
			pstmt.setString(17, bean.getPayNego());
			pstmt.setString(18, bean.getPrefGender());
			pstmt.setString(19, bean.getPrefCert());
			pstmt.setString(20, bean.getEtcCondition());
			pstmt.setString(21, bean.getSituation());
			pstmt.setString(22, bean.getOfferYn());
			pstmt.setInt(   23, bean.getRequestNo());
			pstmt.setString(24, bean.getMemberId());
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/** 요청서를 고칠 때 옛 선택 항목을 지운다. 지운 뒤 insertOption 을 다시 부른다. */
	public void deleteOption(int requestNo, String kind) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "delete from request_option where request_no = ? and kind = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(   1, requestNo);
			pstmt.setString(2, kind);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/** 상태만 바꾼다 — RECRUIT / MATCHED / DONE / CANCELED / EXPIRED */
	public void updateStatus(int requestNo, String status) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update care_request set status = ? where request_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, status);
			pstmt.setInt(   2, requestNo);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 요청서를 취소한다 (MAT-03).
	 * 매칭이 확정되기 전(모집 중)인 본인 요청서만 바뀐다. 번호만 바꿔 남의 요청서를
	 * 취소하지 못하게 아이디와 상태를 함께 본다.
	 * 진행 중이던 문의(CHAT · OFFERED)는 더 이어갈 수 없으므로 함께 종료한다.
	 * 추천 결과를 지우는 일은 Proc 에서 RecommendMgr.deleteRecommend 를 불러서 한다.
	 *
	 * ★ 대화하던 돌보미에게 "대화 종료" 알림을 남긴다 (기능 설계서 10장, 10월 6일 추가)
	 *   마이페이지의 취소(requestProc)와 탈퇴(leaveProc) 둘 다 이 메서드를 부르므로 여기 한 곳에 둔다.
	 *   알림은 같은 연결로 넣는다. AlarmMgr 는 연결을 따로 열어서, 닫기 전에 부르면 연결을 두 개 쓴다.
	 */
	public void cancelRequest(int requestNo, String memberId, String reason) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<Integer> linkNos = new Vector<Integer>();       // 닫을 대화방 번호
		Vector<String>  others  = new Vector<String>();        // 그 대화방의 돌보미

		try {
			con = pool.getConnection();
			sql = "update care_request"
			    + "   set status = 'CANCELED', cancel_reason = ?"
			    + " where request_no = ? and member_id = ? and status = 'RECRUIT'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, (reason == null || "".equals(reason.trim())) ? null : reason.trim());
			pstmt.setInt(   2, requestNo);
			pstmt.setString(3, memberId);

			/* 실제로 취소된 경우에만 문의를 닫는다 */
			if (pstmt.executeUpdate() > 0) {
				pstmt.close();

				/* 닫기 전에 누구와 대화하고 있었는지 읽어 둔다. 닫고 나면 CLOSED 라 구분이 안 된다 */
				sql = "select link_no, caregiver_id from care_link"
				    + " where request_no = ? and status in ('CHAT', 'OFFERED')";
				pstmt = con.prepareStatement(sql);
				pstmt.setInt(1, requestNo);
				rs = pstmt.executeQuery();
				while (rs.next()) {
					linkNos.addElement(rs.getInt(1));
					others.addElement(rs.getString(2));
				}
				rs.close();
				pstmt.close();

				sql = "update care_link set status = 'CLOSED'"
				    + " where request_no = ? and status in ('CHAT', 'OFFERED')";
				pstmt = con.prepareStatement(sql);
				pstmt.setInt(1, requestNo);
				pstmt.executeUpdate();
				pstmt.close();

				/* 대화 종료 알림 — 누르면 그 대화방으로 간다. 대화방은 "종료" 로 보인다 */
				sql = "insert into alarm (member_id, alarm_kind, content, link_url)"
				    + " values (?, 'MATCH', ?, ?)";
				pstmt = con.prepareStatement(sql);
				for (int i = 0; i < others.size(); i++) {
					pstmt.setString(1, others.get(i));
					pstmt.setString(2, "대화하던 돌봄 요청서(#" + requestNo + ")를 보호자가 취소하여 대화가 종료되었습니다.");
					pstmt.setString(3, "/care/chat.jsp?link_no=" + linkNos.get(i));
					pstmt.executeUpdate();
				}
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
	}

	/**
	 * 기간이 지난 요청서를 한꺼번에 만료로 바꾼다 (ADM-08).
	 * 관리자 화면에서 부르거나, 나중에 스케줄러를 붙인다.
	 */
	public void expireOld() {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			// 시작일이 지난 모집 중 요청서를 만료 처리 (10월2일21시수정)
			sql = "update care_request"
			    + "   set status = 'EXPIRED'"
			    + " where status = 'RECRUIT'"
			    + "   and start_date < curdate()";
			pstmt = con.prepareStatement(sql);
			pstmt.executeUpdate();
			pstmt.close();

			// 요청서가 만료되면 아직 진행 중이던 문의·제안 연결도 종료한다 (설계서 3.8 "종료")
			sql = "update care_link set status = 'CLOSED'"
			    + " where status in ('CHAT', 'OFFERED')"
			    + "   and request_no in (select request_no from care_request where status = 'EXPIRED')";
			pstmt = con.prepareStatement(sql);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/* ResultSet 한 줄을 Bean 으로 옮긴다. 메서드마다 똑같이 쓰지 않으려고 따로 뺐다. */
	private CareRequestBean bind(ResultSet rs) throws Exception {
		CareRequestBean b = new CareRequestBean();
		b.setRequestNo(rs.getInt("request_no"));
		b.setMemberId(rs.getString("member_id"));
		b.setTargetType(rs.getString("target_type"));
		b.setTargetEtc(rs.getString("target_etc"));
		b.setAgeRange(rs.getString("age_range"));
		b.setTargetGender(rs.getString("target_gender"));
		b.setMobility(rs.getString("mobility"));
		b.setMobilityEtc(rs.getString("mobility_etc"));
		b.setGu(rs.getString("gu"));
		b.setDong(rs.getString("dong"));
		b.setCareType(rs.getString("care_type"));
		b.setCareTypeEtc(rs.getString("care_type_etc"));
		b.setStartDate(rs.getString("start_date"));
		b.setEndDate(rs.getString("end_date"));
		b.setDayBit(rs.getString("day_bit"));
		b.setStartTime(rs.getString("start_time"));
		b.setEndTime(rs.getString("end_time"));
		b.setPay(rs.getInt("pay"));
		b.setPayNego(rs.getString("pay_nego"));
		b.setPrefGender(rs.getString("pref_gender"));
		b.setPrefCert(rs.getString("pref_cert"));
		b.setEtcCondition(rs.getString("etc_condition"));
		b.setSituation(rs.getString("situation"));
		b.setOfferYn(rs.getString("offer_yn"));
		b.setStatus(rs.getString("status"));
		b.setCaregiverId(rs.getString("caregiver_id"));
		b.setMatchedDate(rs.getString("matched_date"));
		b.setDoneDate(rs.getString("done_date"));
		b.setCancelReason(rs.getString("cancel_reason"));
		b.setRating(rs.getInt("rating"));
		b.setReview(rs.getString("review"));
		b.setReviewDate(rs.getString("review_date"));
		b.setRegDate(rs.getString("reg_date"));
		return b;
	}

	/* ═══════════════════════════════════════════════════════════════
	   열린 요청서 검색 (CGV-08) — 화면 9-2
	   listOpen 은 돌봄 찾기 홈이 쓰고 있어 고치지 않고, 조건이 더 많은 검색을 따로 둔다.
	   모집 중이면서 제안 받기가 켜진 요청서만 나온다.
	   fitId 가 있으면 그 돌보미의 조건과 맞는 것만 나온다 (활동 지역 · 돌볼 수 있는 대상 · 요일이 겹침).
	   ═══════════════════════════════════════════════════════════════ */

	private String whereOpen(String gu, String targetType, String careType, String tagCode,
	                         String fitId, String fitDay, String exceptId, java.util.List<String> params) {
		String w = " where r.status = 'RECRUIT' and r.offer_yn = 'Y'";
		/* 내가 쓴 요청서는 뺀다. 돌보미도 요청서를 쓸 수 있어서, 자기 요청서에 자기가 제안하는 일을 막는다 */
		if (exceptId != null && !"".equals(exceptId)) { w += " and r.member_id != ?"; params.add(exceptId); }
		if (gu != null && !"".equals(gu)) { w += " and r.gu = ?"; params.add(gu); }
		if (targetType != null && !"".equals(targetType)) { w += " and r.target_type = ?"; params.add(targetType); }
		if (careType != null && !"".equals(careType)) { w += " and r.care_type = ?"; params.add(careType); }
		if (tagCode != null && !"".equals(tagCode)) {
			w += " and exists (select 1 from request_option o where o.request_no = r.request_no"
			   + "               and o.kind = 'SITUATION' and o.tag_code = ?)";
			params.add(tagCode);
		}
		if (fitId != null && !"".equals(fitId)) {
			w += " and r.gu in (select o.code_value from caregiver_option o where o.member_id = ? and o.kind = 'REGION')"
			   + " and r.target_type in (select o.code_value from caregiver_option o where o.member_id = ? and o.kind = 'TARGET')";
			params.add(fitId);
			params.add(fitId);
			if (fitDay != null && fitDay.length() == 7) {
				String or = "";
				for (int d = 0; d < 7; d++) {
					if (fitDay.charAt(d) == '1') or += (or.length() > 0 ? " or " : "") + "substring(r.day_bit, " + (d + 1) + ", 1) = '1'";
				}
				if (or.length() > 0) w += " and (" + or + ")";
			}
		}
		return w;
	}

	public int countOpenSearch(String gu, String targetType, String careType, String tagCode,
	                           String fitId, String fitDay, String exceptId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			java.util.List<String> params = new java.util.ArrayList<String>();
			sql = "select count(*) from care_request r"
			    + whereOpen(gu, targetType, careType, tagCode, fitId, fitDay, exceptId, params);
			pstmt = con.prepareStatement(sql);
			for (int i = 0; i < params.size(); i++) pstmt.setString(i + 1, params.get(i));
			rs = pstmt.executeQuery();
			if (rs.next()) count = rs.getInt(1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return count;
	}

	/**
	 * 열린 요청서 한 쪽. sort : new(최신 순, 기본) / pay(금액 높은 순). 최신 순은 작성 일시(reg_date) 기준이다.
	 * myId 는 내가 쓴 요청서를 목록에서 빼는 데 쓴다. 금액을 적지 않은 요청서는 금액 순에서 뒤로 간다.
	 * 같은 시각에 쓴 요청서가 쪽 사이에서 겹치거나 빠지지 않도록 마지막에 request_no 로 한 번 더 가른다.
	 */
	public Vector<CareRequestBean> listOpenSearch(String gu, String targetType, String careType, String tagCode,
	                                              String fitId, String fitDay, String sort, String myId,
	                                              int start, int cnt) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<CareRequestBean> vlist = new Vector<CareRequestBean>();

		try {
			con = pool.getConnection();
			java.util.List<String> params = new java.util.ArrayList<String>();
			sql = "select (r.pay is null or r.pay = 0) as no_pay, r.*"
			    + "  from care_request r"
			    + whereOpen(gu, targetType, careType, tagCode, fitId, fitDay, myId, params);
			if ("pay".equals(sort)) sql += " order by no_pay, r.pay desc, r.reg_date desc, r.request_no desc";
			else                    sql += " order by r.reg_date desc, r.request_no desc";
			sql += " limit ?, ?";

			pstmt = con.prepareStatement(sql);
			int k = 1;
			for (int i = 0; i < params.size(); i++) pstmt.setString(k++, params.get(i));
			pstmt.setInt(k++, start);
			pstmt.setInt(k++, cnt);
			rs = pstmt.executeQuery();
			while (rs.next()) vlist.addElement(bind(rs));
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}
}
