class AddReasonForRequestCanceling < ActiveRecord::Migration
  def up
  	add_column :requests, :reason_for_closing_text, :string unless column_exists?(:requests, :reason_for_closing_text)
  end

  def down
  	remove_column :requests, :reason_for_closing_text if column_exists?(:requests, :reason_for_closing_text)
  end
end
