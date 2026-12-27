require "rails_helper"

RSpec.describe "Public information pages", type: :request do
  let(:modern_browser) { "Mozilla/5.0 Chrome/131.0.0.0 Safari/537.36" }
  let(:request_headers) { { "User-Agent" => modern_browser } }

  it "renders company, support, and platform information pages in the shared public shell" do
    [
      [ "/about", "Building the next generation" ],
      [ "/contact", "This form cannot deliver messages yet" ],
      [ "/community", "Many ways to be part" ],
      [ "/partnerships", "Partnership inquiry" ],
      [ "/press", "Press &amp; media" ],
      [ "/faq", "Frequently asked questions" ],
      [ "/help-center", "Find your way around NEXORA" ],
      [ "/help-center/articles/getting-started", "Getting started with NEXORA" ],
      [ "/getting-started", "Your first steps on NEXORA" ],
      [ "/security", "Security is part of building" ],
      [ "/security/report", "Report a security issue responsibly" ],
      [ "/responsible-disclosure", "Responsible disclosure guidance" ],
      [ "/status", "Live monitoring unavailable" ],
      [ "/sitemap", "HTML Sitemap" ]
    ].each do |path, content|
      get path, headers: request_headers

      expect(response).to have_http_status(:ok), "expected #{path} to render"
      expect(response.body).to include('class="site-header"')
      expect(response.body).to include('class="site-footer"')
      expect(CGI.unescapeHTML(response.body)).to include(CGI.unescapeHTML(content))
    end
  end

  it "marks draft legal pages for review and keeps legacy policy routes working" do
    [ "/privacy-policy", "/terms-and-conditions", "/cookie-policy", "/community-guidelines", "/intellectual-property", "/refund-policy", "/accessibility" ].each do |path|
      get path, headers: request_headers

      expect(response).to have_http_status(:ok), "expected #{path} to render"
      expect(response.body).to include('name="robots" content="noindex,follow"')
      expect(response.body).to include("Draft")
    end

    get "/privacy", headers: request_headers
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Privacy Policy")

    get "/terms", headers: request_headers
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Terms and Conditions")

    get "/code-of-conduct", headers: request_headers
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Community Guidelines")
  end

  it "provides FAQ filtering, article feedback, and audience tabs without claiming submission" do
    get faq_path, headers: request_headers
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('data-controller="faq-filter"')
    expect(response.body).to include('data-faq-filter-target="item"')

    get help_article_path(slug: "getting-started"), headers: request_headers
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Your choice stays on this page")

    get getting_started_path, headers: request_headers
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('role="tablist"')
    expect(response.body).to include('data-controller="audience-tabs"')
  end

  it "returns not found for unknown help articles" do
    get "/help-center/articles/not-a-real-guide", headers: request_headers

    expect(response).to have_http_status(:not_found)
  end

  it "renders valid sitemap HTML and XML with public help articles" do
    get sitemap_path, headers: request_headers
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Getting started with NEXORA")

    get sitemap_xml_path, headers: request_headers
    expect(response).to have_http_status(:ok), response.body
    expect(response.media_type).to eq("application/xml")
    expect(response.body).to include('<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">')
    expect(response.body).to include("<loc>http://www.example.com/help-center/articles/getting-started</loc>")
  end
end
