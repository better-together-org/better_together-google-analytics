# frozen_string_literal: true

require 'rails_helper'

RSpec.describe BetterTogether::GoogleAnalytics do
  it 'is bundled into the host app Community Engine boots' do
    expect(Gem.loaded_specs).to include('better_together-google-analytics')
  end

  it 'declares a version' do
    expect(BetterTogether::GoogleAnalytics::VERSION).to match(/\A\d+\.\d+\.\d+/)
  end
end
