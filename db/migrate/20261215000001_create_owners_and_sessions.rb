class CreateOwnersAndSessions < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :name, null: false
      t.string :email, null: false
      t.string :password_salt, null: false
      t.string :password_digest, null: false
      t.timestamps
      t.index :email, unique: true
    end

    create_table :teams do |t|
      t.string :name, null: false
      t.timestamps
    end

    create_table :stocks do |t|
      t.string :symbol, null: false
      t.string :name, null: false
      t.timestamps
      t.index :symbol, unique: true
    end

    create_table :sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.string :token_digest, null: false
      t.datetime :expires_at, null: false
      t.timestamps
      t.index :token_digest, unique: true
    end
  end
end
