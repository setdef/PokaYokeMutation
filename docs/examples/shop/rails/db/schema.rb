# frozen_string_literal: true

#--
# SPDX-SnippetBegin
# SPDX-License-Identifier: MIT-0
# SPDX-SnippetCopyrightText: 2026 setdef
#++

ActiveRecord::Schema[8.1].define do
  create_table("invoices", force: :cascade) do |t|
    t.date("due_on", null: false)
  end

  create_table("line_items", force: :cascade) do |t|
    t.references("invoice", null: false, foreign_key: true)
    t.string("description", null: false)
    t.integer("price", null: false)
    t.integer("quantity", null: false, default: 1)
  end
end
#--
# SPDX-SnippetEnd
#++
