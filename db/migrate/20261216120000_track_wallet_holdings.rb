class TrackWalletHoldings < ActiveRecord::Migration[8.1]
  def change
    add_column :owned_arts, :held, :boolean, default: true, null: false
    add_column :owned_arts, :spam, :boolean, default: false, null: false
  end
end
