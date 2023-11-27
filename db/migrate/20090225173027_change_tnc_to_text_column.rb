class ChangeTncToTextColumn < ActiveRecord::Migration
  def self.up
    change_column :quote_tenders_responses, :terms_and_conditions, :text
  end

  def self.down
    change_column :quote_tenders_responses, :terms_and_conditions, :string
  end
end
