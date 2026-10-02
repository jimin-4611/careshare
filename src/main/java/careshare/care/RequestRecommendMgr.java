package careshare.care;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.Time;
import java.util.Vector;

import careshare.common.DBConnectionMgr;

/**
 * 돌보미에게 맞는 열린 요청서 추천 (CGV-04) — 케어 ② 담당
 *
 * 요청서 → 돌보미 추천(RecommendMgr)의 반대 방향이다. 그쪽은 요청서 한 건에 맞는 돌보미를 골라
 * recommend 표에 저장하고, 이쪽은 돌보미 한 명에게 맞는 요청서를 그때그때 계산해서 돌려준다.
 * (listForProfile 처럼 저장하지 않는다. 새 요청서가 올라올 때마다 모든 돌보미의 결과를 고쳐 둘 필요가 없다)
 *
 * 기준은 같은 점수다. 일정 28 · 업무 24 · 상황 경험 14 · 평점 14 · 신뢰와 응답 15 · 선호 성별 5
 *   - 일정은 모집 중인 내 구직 공고가 있으면 그 공고의 요일·시각을, 없으면 프로필의 값을 쓴다.
 *   - 후보 : 모집 중 · 제안 받기가 켜짐 · 내 활동 지역 · 내가 돌볼 수 있는 대상 · 내가 쓴 것이 아님
 *   - 요일과 시각이 절반도 안 겹치면 후보에서 뺀다 (RecommendMgr 와 같은 기준).
 *
 * 돌려주는 RecommendBean 에는 요청서 번호(requestNo) · 점수(score) · 추천 이유(reason) 만 채운다.
 * 요청서 내용은 RequestMgr.getRequest 로 읽는다.
 * 작성 규칙은 careshare.common.MemberMgr 와 같다.
 */
public class RequestRecommendMgr {

	private static final double MIN_TIME_RATE = 0.5;
	private static final double MIN_DAY_RATE  = 0.5;

	private DBConnectionMgr pool;

	public RequestRecommendMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	/** 돌보미에게 맞는 열린 요청서를 점수 순으로 limit 개. 승인된 돌보미가 아니면 빈 목록이다 */
	public Vector<RecommendBean> listForCaregiver(String memberId, int limit) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<RecommendBean> list = new Vector<RecommendBean>();

		try {
			con = pool.getConnection();

			/* 1. 내 조건 — 프로필 */
			sql = "select c.day_bit, c.start_time, c.end_time, c.avg_rating, c.review_count, c.response_rate,"
			    + "       c.gender, m.match_grade"
			    + "  from caregiver c join member m on m.member_id = c.member_id"
			    + " where c.member_id = ? and c.approve_status = 'APPROVED' and c.active_yn = 'Y'"
			    + "   and m.status = 'ACTIVE' and m.match_grade != 'LIMITED'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			if (!rs.next()) return list;

			String cDay    = rs.getString("day_bit");
			Time   cStart  = rs.getTime("start_time");
			Time   cEnd    = rs.getTime("end_time");
			double rating  = (rs.getInt("review_count") > 0) ? rs.getDouble("avg_rating") : 3.0;
			double rate    = rating / 5.0;
			double trust   = (gradeScore(rs.getString("match_grade")) + rs.getInt("response_rate") / 100.0) / 2.0;
			String cGender = rs.getString("gender");
			rs.close();
			pstmt.close();

			/* 모집 중인 구직 공고가 있으면 그 공고의 요일·시각이 기준이다 */
			sql = "select day_bit, start_time, end_time from job_post"
			    + " where member_id = ? and status = 'OPEN' and end_date >= curdate()"
			    + " order by post_no desc limit 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				cDay   = rs.getString("day_bit");
				cStart = rs.getTime("start_time");
				cEnd   = rs.getTime("end_time");
			}
			rs.close();
			pstmt.close();

			Vector<String> cTask = getCgvOption(con, memberId, "TASK");
			Vector<String> cExp  = getCgvOption(con, memberId, "EXP");

			/* 2. 후보 요청서 */
			sql = "select r.request_no, r.day_bit, r.start_time, r.end_time, r.pref_gender"
			    + "  from care_request r"
			    + " where r.status = 'RECRUIT' and r.offer_yn = 'Y' and r.member_id != ?"
			    + "   and r.gu in (select o.code_value from caregiver_option o where o.member_id = ? and o.kind = 'REGION')"
			    + "   and r.target_type in (select o.code_value from caregiver_option o where o.member_id = ? and o.kind = 'TARGET')";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.setString(2, memberId);
			pstmt.setString(3, memberId);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				int reqNo = rs.getInt("request_no");

				double dayRate  = dayOverlap(rs.getString("day_bit"), cDay);
				double timeRate = timeOverlap(rs.getTime("start_time"), rs.getTime("end_time"), cStart, cEnd);
				if (dayRate < MIN_DAY_RATE || timeRate < MIN_TIME_RATE) continue;
				double sched = dayRate * timeRate;

				Vector<String> rHelp = getReqOption(con, reqNo, "HELP");
				Vector<String> rTag  = getReqOption(con, reqNo, "SITUATION");
				double task = ratio(rHelp, cTask);
				double expr = ratio(rTag, cExp);

				String prefG = rs.getString("pref_gender");
				double gender = (prefG == null || prefG.trim().equals("") || prefG.equals(cGender)) ? 1.0 : 0.0;

				int score = (int) Math.round(sched * 28 + task * 24 + expr * 14 + rate * 14 + trust * 15 + gender * 5);

				RecommendBean bean = new RecommendBean();
				bean.setDirection("TO_REQUEST");
				bean.setRequestNo(reqNo);
				bean.setCaregiverId(memberId);
				bean.setScore(score);
				bean.setReason(makeReason(sched, task, rTag, cExp));
				list.add(bean);
			}

			list.sort((a, b) -> b.getScore() - a.getScore());
			while (list.size() > limit) list.remove(list.size() - 1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return list;
	}

	/* ── 아래는 RecommendMgr 와 같은 계산이다. 그쪽이 private 이라 같은 식을 둔다 ── */

	private double dayOverlap(String rDay, String cDay) {
		if (rDay == null || cDay == null || rDay.length() < 7 || cDay.length() < 7) return 0;
		int need = 0, both = 0;
		for (int i = 0; i < 7; i++) {
			if (rDay.charAt(i) == '1') {
				need++;
				if (cDay.charAt(i) == '1') both++;
			}
		}
		return (need == 0) ? 1.0 : (double) both / need;
	}

	/** 종료가 시작보다 이르면 자정을 넘은 것(야간)이다. 돌보미 구간을 하루 앞뒤로 밀어 세 번 비교한다 */
	private double timeOverlap(Time rs, Time re, Time cs, Time ce) {
		if (rs == null || re == null || cs == null || ce == null) return 0;
		int r1 = toMin(rs), r2 = toMin(re);
		int c1 = toMin(cs), c2 = toMin(ce);
		if (r2 <= r1) r2 += 1440;
		if (c2 <= c1) c2 += 1440;
		int both = overlap(r1, r2, c1, c2) + overlap(r1, r2, c1 + 1440, c2 + 1440) + overlap(r1, r2, c1 - 1440, c2 - 1440);
		int need = r2 - r1;
		return (need <= 0) ? 0 : Math.min(1.0, (double) both / need);
	}

	private int overlap(int a1, int a2, int b1, int b2) {
		int v = Math.min(a2, b2) - Math.max(a1, b1);
		return (v > 0) ? v : 0;
	}

	private int toMin(Time t) {
		String s = t.toString();
		return Integer.parseInt(s.substring(0, 2)) * 60 + Integer.parseInt(s.substring(3, 5));
	}

	private double ratio(Vector<String> need, Vector<String> have) {
		if (need == null || need.size() == 0) return 1.0;
		int cnt = 0;
		for (int i = 0; i < need.size(); i++) if (have.contains(need.get(i))) cnt++;
		return (double) cnt / need.size();
	}

	private double gradeScore(String grade) {
		if ("EXCELLENT".equals(grade)) return 1.0;
		if ("NORMAL".equals(grade))    return 0.7;
		if ("CAUTION".equals(grade))   return 0.3;
		return 0.0;
	}

	/** 추천 이유 — 점수 기여가 큰 항목만 적는다. 상황 태그는 코드라 화면에서 이름으로 바꿔 쓸 수 있게 코드째 둔다 */
	private String makeReason(double sched, double task, Vector<String> rTag, Vector<String> cExp) {
		StringBuffer sb = new StringBuffer();
		if (sched >= 0.99) sb.append("내 일정과 모두 일치");
		else if (sched >= 0.6) sb.append("내 일정과 대부분 맞음");
		if (task >= 0.99) {
			if (sb.length() > 0) sb.append(" · ");
			sb.append("필요한 도움 모두 가능");
		}
		for (int i = 0; i < rTag.size(); i++) {
			if (cExp.contains(rTag.get(i))) {
				if (sb.length() > 0) sb.append(" · ");
				sb.append("같은 상황 돌봄 경험 있음");
				break;
			}
		}
		return sb.length() == 0 ? "활동 지역과 돌볼 대상이 맞음" : sb.toString();
	}

	private Vector<String> getCgvOption(Connection con, String memberId, String kind) throws Exception {
		Vector<String> v = new Vector<String>();
		PreparedStatement p = null;
		ResultSet r = null;
		try {
			p = con.prepareStatement("select code_value, tag_code from caregiver_option where member_id = ? and kind = ?");
			p.setString(1, memberId);
			p.setString(2, kind);
			r = p.executeQuery();
			while (r.next()) {
				String val = "EXP".equals(kind) ? r.getString("tag_code") : r.getString("code_value");
				if (val != null) v.add(val);
			}
		} finally {
			if (r != null) r.close();
			if (p != null) p.close();
		}
		return v;
	}

	private Vector<String> getReqOption(Connection con, int requestNo, String kind) throws Exception {
		Vector<String> v = new Vector<String>();
		PreparedStatement p = null;
		ResultSet r = null;
		try {
			p = con.prepareStatement("select code_value, tag_code from request_option where request_no = ? and kind = ?");
			p.setInt(1, requestNo);
			p.setString(2, kind);
			r = p.executeQuery();
			while (r.next()) {
				String val = "SITUATION".equals(kind) ? r.getString("tag_code") : r.getString("code_value");
				if (val != null) v.add(val);
			}
		} finally {
			if (r != null) r.close();
			if (p != null) p.close();
		}
		return v;
	}
}
