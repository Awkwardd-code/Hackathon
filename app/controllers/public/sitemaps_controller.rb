module Public
  class SitemapsController < ApplicationController
    layout "information"

    GROUPS = [
      [ "Main Pages", [ [ "Home", "/" ], [ "Hackathons", "/hackathons" ], [ "News", "/announcements" ] ] ],
      [ "Learning", [ [ "Skills", "/skills" ], [ "Growth", "/growth" ] ] ],
      [ "Careers and Bounties", [ [ "Careers", "/careers" ], [ "Bounties", "/bounties" ] ] ],
      [ "Community", [ [ "About NEXORA", "/about" ], [ "Community", "/community" ], [ "Partnerships", "/partnerships" ], [ "Press and Media", "/press" ] ] ],
      [ "Support", [ [ "Contact", "/contact" ], [ "Frequently Asked Questions", "/faq" ], [ "Help Center", "/help-center" ], [ "Getting Started", "/getting-started" ] ] ],
      [ "Legal", [ [ "Privacy Policy", "/privacy-policy" ], [ "Terms and Conditions", "/terms-and-conditions" ], [ "Cookie Policy", "/cookie-policy" ], [ "Community Guidelines", "/community-guidelines" ], [ "Intellectual Property", "/intellectual-property" ], [ "Refund Policy", "/refund-policy" ], [ "Accessibility", "/accessibility" ] ] ],
      [ "Security", [ [ "Security Center", "/security" ], [ "Report a Security Issue", "/security/report" ], [ "Responsible Disclosure", "/responsible-disclosure" ] ] ],
      [ "Platform", [ [ "Status", "/status" ] ] ]
    ].freeze

    def show
      @page_title = "HTML Sitemap"
      @meta_description = "Browse public NEXORA pages by topic."
      @canonical_url = "#{request.base_url}/sitemap"
      @sitemap_groups = GROUPS.map do |group, links|
        if group == "Support"
          articles = Public::HelpCenterController::ARTICLES.map do |slug, article|
            [ article.fetch(:title), "/help-center/articles/#{slug}" ]
          end
          [ group, links + articles ]
        else
          [ group, links ]
        end
      end
    end

    def xml
      urls = GROUPS.flat_map { |_, links| links.map(&:last) }
      urls.concat(Public::HelpCenterController::ARTICLES.keys.map { |slug| "/help-center/articles/#{slug}" })
      @sitemap_urls = urls.uniq.map { |path| "#{request.base_url}#{path}" }

      locations = @sitemap_urls.map do |url|
        "  <url><loc>#{ERB::Util.html_escape(url)}</loc></url>"
      end
      document = [
        %(<?xml version="1.0" encoding="UTF-8"?>),
        %(<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">),
        *locations,
        "</urlset>"
      ].join("\n")
      render body: document, content_type: "application/xml", layout: false
    end
  end
end
