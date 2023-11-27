
<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="/invoice">
Hello,

Invoice# <xsl:value-of select="number"/> has been marked as Short Term Credit by <xsl:value-of select="event-creator/name"/>

For more details on the invoice, please check invoice online.</td></tr>

Powered by www.shipx.in


</xsl:template>
</xsl:stylesheet>