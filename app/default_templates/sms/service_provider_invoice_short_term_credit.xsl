<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/invoice">
Invoice# <xsl:value-of select="number"/> has been marked as Short Term credit by <xsl:value-of select="event-creator/name"/>
</xsl:template>
</xsl:stylesheet>