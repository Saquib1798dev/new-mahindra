class CreateTtexceptions < ActiveRecord::Migration
  def self.up
    create_table :ttexceptions do |t|

      t.timestamps
    end
  end

  def self.down
    drop_table :ttexceptions
  end
end
