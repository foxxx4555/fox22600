-- 1. Profiles Table
CREATE TABLE profiles (
    id UUID REFERENCES auth.users ON DELETE CASCADE PRIMARY KEY,
    full_name TEXT,
    job_title TEXT,
    company TEXT,
    city TEXT,
    specialty TEXT,
    membership_status TEXT DEFAULT 'pending',
    -- 'pending', 'active', 'suspended', 'rejected'
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW())
);
-- 2. Channels Table
CREATE TABLE channels (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name TEXT NOT NULL,
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW())
);
-- 3. Messages Table
CREATE TABLE messages (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    channel_id UUID REFERENCES channels(id) ON DELETE CASCADE,
    user_id UUID REFERENCES auth.users ON DELETE CASCADE,
    content TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW())
);
-- Enable Realtime
ALTER PUBLICATION supabase_realtime
ADD TABLE messages;
-- Insert Default Channels
INSERT INTO channels (name, description)
VALUES ('general', 'General discussions for all members'),
    ('questions', 'Ask anything and get expert help'),
    (
        'jobs',
        'Share and discover career opportunities'
    ),
    (
        'training',
        'Professional development and resources'
    );
-- Row Level Security (RLS) - Basic Setup
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE channels ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;
-- Policies for Profiles
CREATE POLICY "Public profiles are viewable by active members" ON profiles FOR
SELECT USING (
        auth.uid() IN (
            SELECT id
            FROM profiles
            WHERE membership_status = 'active'
        )
        OR auth.uid() = id
    );
CREATE POLICY "Users can insert their own profile" ON profiles FOR
INSERT WITH CHECK (auth.uid() = id);
CREATE POLICY "Users can update their own profile" ON profiles FOR
UPDATE USING (auth.uid() = id);
-- Policies for Messages
CREATE POLICY "Messages viewable by active members" ON messages FOR
SELECT USING (
        EXISTS (
            SELECT 1
            FROM profiles
            WHERE id = auth.uid()
                AND membership_status = 'active'
        )
    );
CREATE POLICY "Active members can send messages" ON messages FOR
INSERT WITH CHECK (
        EXISTS (
            SELECT 1
            FROM profiles
            WHERE id = auth.uid()
                AND membership_status = 'active'
        )
    );