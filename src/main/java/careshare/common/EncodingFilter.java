package careshare.common;

import java.io.IOException;

import jakarta.servlet.Filter;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.ServletRequest;
import jakarta.servlet.ServletResponse;
import jakarta.servlet.annotation.WebFilter;

/**
 * 한글 깨짐 방지.
 *
 * POST 폼마다 request.setCharacterEncoding("UTF-8") 을 넣어야 하는데
 * 네 명이 각자 만들면 한 명은 반드시 빠뜨린다. 그러면 그 화면만 한글이 깨진다.
 * 이 필터를 두면 전체에 한 번에 적용된다.
 *
 * web.xml 에 등록할 필요 없이 @WebFilter 하나로 동작한다.
 * 단, 파일 업로드(cos-jakarta) 요청은 MultipartRequest 가 자체로 인코딩을 받으므로
 * 여기서 건드리지 않아도 된다.
 */
@WebFilter("/*")
public class EncodingFilter implements Filter {

	public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
			throws IOException, ServletException {

		request.setCharacterEncoding("UTF-8");
		response.setCharacterEncoding("UTF-8");
		chain.doFilter(request, response);
	}
}
