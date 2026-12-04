SharedItems = {
    water    = { label = 'Water',    weight = 500, stack = true,  useable = true,  image = 'water.png',    description = 'A bottle of water' },
    bread    = { label = 'Bread',    weight = 300, stack = true,  useable = true,  image = 'bread.png',    description = 'A fresh loaf' },
    bandage  = { label = 'Bandage',  weight = 100, stack = true,  useable = true,  image = 'bandage.png',  description = 'Restores some health' },
    phone    = { label = 'Phone',    weight = 200, stack = false, useable = false, image = 'phone.png',    description = 'A mobile phone' },
    lockpick = { label = 'Lockpick', weight = 150, stack = true,  useable = false, image = 'lockpick.png', description = 'For stubborn locks' },
}
for name, item in pairs(SharedItems) do item.name = name end
