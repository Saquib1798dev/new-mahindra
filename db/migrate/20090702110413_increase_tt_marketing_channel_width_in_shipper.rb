class IncreaseTtMarketingChannelWidthInShipper < ActiveRecord::Migration
  def self.up
   execute "ALTER TABLE companies MODIFY tt_marketing_channel VARCHAR(20);"
  end

  def self.down
  end
end
