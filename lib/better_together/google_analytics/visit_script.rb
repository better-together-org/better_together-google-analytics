# frozen_string_literal: true

require 'json'

module BetterTogether
  module GoogleAnalytics
    module VisitScript
      module_function

      SENSITIVE_PARAMS = %w[
        invitation_code token reset_password_token confirmation_token unlock_token access_token code state
      ].freeze

      CONSENT_RESEND = "window.addEventListener('better_together:consent', function() { if (sentDenied && granted()) send(true); });"

      # Page views are sent by hand so each visit can be checked against the page's
      # bt-third-party-tracking meta tag. This script stays loaded across Turbo visits, so the check
      # runs on every turbo:load, and measurement is switched off as soon as a visit starts, before
      # the browser history changes, so a private destination is never reported. Query parameters
      # that carry tokens are removed from the reported address.
      #
      # Turbo specifics handled here:
      # - A visit another listener cancels (for example the unsaved-changes prompt) restores
      #   measurement; otherwise it would stay off until the next completed visit.
      # - Each view reports the previous view as page_referrer, because the document referrer
      #   never changes during Turbo navigation.
      # - Anchor-only changes on the same page are not new views.
      # - A first view sent while analytics consent was still denied is sent again when the visitor
      #   grants it, because Google drops the denied one from reports.
      # Google's own "page changes based on browser history events" enhanced measurement sends a
      # second page_view for every Turbo visit. It cannot be turned off from the tag, so it must be
      # disabled on the data stream (see docs/turbo-page-views.md).
      def render(gtag_id, respect_dnt, consent_mode: false) # rubocop:disable Metrics/MethodLength
        id = gtag_id.to_json
        <<~JS.strip
          (function() {
            var id = #{id}, sensitive = #{SENSITIVE_PARAMS.to_json}, last = null, viewed = null, referrer = null, sentDenied = false;
            var dnt = #{respect_dnt ? '(navigator.doNotTrack === "1" || window.doNotTrack === "1")' : 'false'};
            function allowed() {
              var meta = document.querySelector('meta[name="bt-third-party-tracking"]');
              return !meta || meta.getAttribute('content') !== 'off';
            }
            function location_without_secrets() {
              try {
                var url = new URL(window.location.href);
                sensitive.forEach(function(key) { url.searchParams.delete(key); });
                return url.toString();
              } catch (e) { return window.location.href; }
            }
            function without_hash(href) { return href.split('#')[0]; }
            function granted() { return window.btGaGranted !== false; }
            function restore() { window["ga-disable-" + id] = dnt || !allowed(); }
            function send(again) {
              var on = allowed();
              window["ga-disable-" + id] = dnt || !on;
              if (!on || dnt) return;
              var here = without_hash(window.location.href);
              if (!again && last === here) return;
              if (!again) { referrer = viewed; last = here; }
              var params = { page_location: location_without_secrets(), page_title: document.title };
              if (referrer) params.page_referrer = referrer;
              viewed = params.page_location;
              sentDenied = !granted();
              gtag('event', 'page_view', params);
            }
            function visit() { send(false); }
            document.addEventListener('turbo:before-visit', function(event) {
              window["ga-disable-" + id] = true;
              setTimeout(function() { if (event.defaultPrevented) restore(); }, 0);
            });
            document.addEventListener('turbo:load', visit);
            window.addEventListener('pageshow', function(event) { if (event.persisted) restore(); });
            #{CONSENT_RESEND if consent_mode}
            if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', visit); else visit();
          })();
        JS
      end
    end
  end
end
