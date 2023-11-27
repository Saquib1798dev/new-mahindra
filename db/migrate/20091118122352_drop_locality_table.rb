class DropLocalityTable < ActiveRecord::Migration
  def self.up
    remove_column :pin_codes, :locality_id
    drop_table    :localities

    rescue Exception => e
    begin
      puts e.message
      puts e.backtrace.inspect
      self.down
      raise e
    end
  end

  def self.down
    create_table "localities", :force => true do |t|
      t.integer  "city_id"
      t.string   "name"
      t.datetime "created_at"
      t.datetime "updated_at"
    end
    add_column :pin_codes, :locality_id, :integer

    rescue Exception => e
      nil
  end
end
