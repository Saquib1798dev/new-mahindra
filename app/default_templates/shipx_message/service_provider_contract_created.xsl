<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text" />
<xsl:template match="/eventable">
Hello,

Contract# <xsl:value-of select="name"/> has been created between <xsl:value-of select="vendor-name"/> and <xsl:value-of select="customer-name"/>.

For more details on the contract, please check contract online.
--
</xsl:template>
</xsl:stylesheet>