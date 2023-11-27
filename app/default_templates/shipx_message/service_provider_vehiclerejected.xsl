<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

Vehicle# <xsl:value-of select="registration-number"/> has been rejected during CheckIN.


Owners name           : <xsl:value-of select="owners-name"/>
Type of Vehicle       : <xsl:value-of select="truck-category-name"/>

--
Powered by www.shipx.in
</xsl:template>
</xsl:stylesheet>