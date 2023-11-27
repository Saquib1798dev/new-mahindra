class ChangeAsyncRequestsTableColumnNames < ActiveRecord::Migration
  def change
    change_table :async_requests do |t|
      t.rename :name, :string
      t.rename :action, :request
    end
  end
end
