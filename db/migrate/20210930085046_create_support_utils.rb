class CreateSupportUtils < ActiveRecord::Migration
  def change
    create_table :support_utils do |t|

      t.timestamps
    end
  end
end
