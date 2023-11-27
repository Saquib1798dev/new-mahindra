<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text" />
<xsl:template match="/eventable">
Hello,

Operational Event was recorded on Challan #<xsl:value-of select="number"/> at <xsl:value-of select="occured-at"/> by <xsl:value-of select="user-name"/>.
</xsl:template>
</xsl:stylesheet>