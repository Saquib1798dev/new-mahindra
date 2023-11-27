<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/payment">
Hello,

New receipt #<xsl:value-of select="shipx-payment-reference"/> has been created for  <xsl:value-of select="payment-entity-class"/> #<xsl:value-of select="payment-entity-number"/>.

Details of new receipt are as below.

Payment Type          : <xsl:value-of select="payment_type"/>
Payor                 : <xsl:value-of select="payor-name"/>
Payee                 : <xsl:value-of select="payee-name"/>
Amount Paid           : <xsl:value-of select="amount-paid"/>
TDS                   : <xsl:value-of select="tds-amount"/>
Total Amount          : <xsl:value-of select="amount"/>
Payment Date          : <xsl:value-of select="payment-date"/>
Payment Mode          : <xsl:value-of select="payment-mode"/>
Payment Detail        : <xsl:value-of select="payment-details"/>
Payment Status        : <xsl:value-of select="status"/>
Notes                 : <xsl:value-of select="notes"/>
</xsl:template>
</xsl:stylesheet>
