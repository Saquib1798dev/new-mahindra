<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/payment">New receipt #<xsl:value-of select="shipx-payment-reference"/> has been created for  <xsl:value-of select="payment-entity-class"/> #<xsl:value-of select="payment-entity-number"/>.
Amount: <xsl:value-of select="amount"/>
Payment Date: <xsl:value-of select="payment-date"/>
Mode: <xsl:value-of select="payment-mode"/>
Status: <xsl:value-of select="status"/>
</xsl:template>
</xsl:stylesheet>
