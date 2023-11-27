class ContentChargeLine < ActiveRecord::Migration
  def up
    unless table_exists?(:content_charge_lines)
      create_table :content_charge_lines do |t|
        t.integer :lr_content_id
        t.integer :charge_line_item_id
        t.integer :product_category_id
      end
      add_index :content_charge_lines, :lr_content_id
      add_index :content_charge_lines, :charge_line_item_id
    end
  end

  def down
    drop_table :content_charge_lines if table_exists?(:content_charge_lines)
  end
end
