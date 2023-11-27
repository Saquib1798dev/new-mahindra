class AddSubscribedCharges < ActiveRecord::Migration
  def up
    unless table_exists?(:subscribed_charges)
    	create_table :subscribed_charges do |t|
        t.references  :subscribed_to, polymorphic: true
        t.string      :charge_type
        t.timestamps
        t.userstamps
      end
      add_index :subscribed_charges, [:subscribed_to_id, :subscribed_to_type], name: :index_subscribed_charges_on_subscribed_to
    end
  end

  def down
    drop_table :subscribed_charges if table_exists?(:subscribed_charges)
  end
end
