class CreateReservations < ActiveRecord::Migration[7.0]
  def change
    enable_extension 'btree_gist' unless extension_enabled?('btree_gist')

    create_table :reservations do |t|
      # time_range stores a tstzrange (timestamp with time zone range)
      t.column :time_range, :tstzrange, null: false

      t.timestamps
    end

    # Add a GIST index for range queries
    add_index :reservations, :time_range, using: :gist
  end
end
