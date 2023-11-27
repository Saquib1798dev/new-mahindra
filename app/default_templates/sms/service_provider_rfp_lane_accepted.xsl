<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
RFP# <xsl:value-of select="reference"/> response accepted by <xsl:value-of select="requester-name"/>.
</xsl:template>
</xsl:stylesheet>
