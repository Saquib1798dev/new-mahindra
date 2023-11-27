<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
 <xsl:output method="text"/>
<xsl:template match="/pod">
 Hello,

  Pod for consignment # <xsl:value-of select="lr-number"/> has been marked unclean with notes: <xsl:value-of select = "pod-notes"/>

--
Powered by www.shipx.in
</xsl:template>
</xsl:stylesheet>