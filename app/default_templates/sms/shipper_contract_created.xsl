<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text" />
<xsl:template match="/eventable">
Contract# <xsl:value-of select="name"/> has been created between <xsl:value-of select="vendor-name"/> and <xsl:value-of select="customer-name"/>.
</xsl:template>
</xsl:stylesheet>