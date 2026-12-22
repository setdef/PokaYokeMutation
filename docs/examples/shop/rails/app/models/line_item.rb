# frozen_string_literal: true

#--
# SPDX-SnippetBegin
# SPDX-License-Identifier: MIT-0
# SPDX-SnippetCopyrightText: 2026 setdef
#++

# One product on an invoice: its price in cents, and how many the customer
# ordered.
class LineItem < ApplicationRecord
  belongs_to :invoice
end
#--
# SPDX-SnippetEnd
#++
