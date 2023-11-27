class AddClosingReasonAttributesInQuotes < ActiveRecord::Migration
  def self.up
    add_column :quotes, :reason_for_closing, :integer
    add_column :quotes, :reason_for_closing_additional_text, :string
  end

  def self.down
    remove_column :quotes, :reason_for_closing_
    remove_column :quotes, :reason_for_closing_additional_text
  end
end
